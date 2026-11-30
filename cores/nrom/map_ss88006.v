// n8-open: Jaleco SS88006 (iNES mapper 18) for the EverDrive N8 clone.
//
// Written from the public documentation (NESdev wiki: INES Mapper 018), not
// from any existing HDL.
//
// The chip sees only A14-A12, A1-A0 and D3-D0 of $8000-$FFFF; bank numbers
// are written as two 4-bit halves at neighbouring addresses (low half
// first):
//   $8000/$8001  8 KB PRG bank at $8000 (6 bits: low 4, high 2)
//   $8002/$8003  8 KB PRG bank at $A000
//   $9000/$9001  8 KB PRG bank at $C000; $E000-$FFFF = the last 8 KB
//   $9002        PRG RAM: bit 0 enable, bit 1 write allow (opposite MMC3)
//   $A000-$D003  1 KB CHR banks (8 bits): $A000/$A001 PPU $0000, $A002/$A003
//                $0400, $B000/$B001 $0800 ... $D002/$D003 $1C00
//   $E000-$E003  IRQ reload value, 4 bits each, least significant first
//   $F000        reload the counter from the reload value, acknowledge
//   $F001        bit 0 count, bit 1 12-bit, bit 2 8-bit, bit 3 4-bit counter
//                (bit 3 over bit 2 over bit 1; none: 16-bit); acknowledges
//   $F002        mirroring: 0 horizontal, 1 vertical, 2 one-screen low,
//                3 one-screen high
//   $F003        ADPCM speech chip (uPD7755/7756) on some boards: not
//                present here, writes are ignored (no voice samples)
// IRQ: while counting, the counter counts down every CPU cycle; only the
// low 4/8/12/16 bits take part, the bits above keep their value. A borrow
// out of that field raises the IRQ, held until a $F000/$F001 write.
// Not documented, chosen: the counter keeps counting after the borrow (the
// wiki's 4-bit example continues from $1230 to $123F); power-on and the
// menu's reset clear every register except the PRG RAM bits, which start as
// enabled and writable (a game that never writes $9002 keeps its save).
// PRG RAM: 8 KB (save SRAM page 0, like the other cores). No bus conflicts.
//
// NTSC game on a PAL console (map_cfg[6], set by the menu): the counter
// counts CPU cycles from the game's NMI; pal_cyc.v holds it for the extra
// PAL vblank and counts 16 per 15 cycles while the PPU renders (shared with
// FME-7). Without the bit the counter behaves exactly like the chip.

module map_ss88006 (
    input         mclk,          // M2 on a clock pin (falling edge)
    input         m2,
    input         clk,           // board clock (PPU activity, PAL correction)
    input         ppu_rd,        // /RD
    input  [6:0]  map_cfg,       // bit 6: NTSC game on a PAL console
    input         rst,           // 1 while the menu map is active
    input  [7:0]  cpu_dat,
    input  [14:0] cpu_addr,
    input         cpu_ce,        // /ROMSEL
    input         cpu_rw,
    input  [13:0] ppu_addr,
    input         ppu_wr,        // /WR
    input         chr_is_ram,

    output reg [18:10] prg_a,
    output         prg_rom,
    output         prg_ram,
    output         prg_wr,
    output [18:10] chr_a,
    output         chr_sel,
    output         chr_wr,
    output reg     ciram_a10,
    output         ciram_sel,
    output         irq
);
    reg [5:0]  prg8 = 6'd0, prgA = 6'd0, prgC = 6'd0;
    reg [7:0]  chr [0:7];
    reg [1:0]  ramc  = 2'b11;        // $9002: bit 0 enable, bit 1 write allow
    reg [1:0]  mir   = 2'd0;
    reg [15:0] rld   = 16'd0;        // reload value
    reg [15:0] cnt   = 16'd0;
    reg [3:0]  ctl   = 4'd0;         // $F001
    reg        irq_p = 1'b0;
    integer i;
    initial for (i = 0; i < 8; i = i + 1) chr[i] = 8'd0;

    wire rom_area = ~cpu_ce;                                // $8000-$FFFF
    wire ram_area =  cpu_ce & (cpu_addr[14:13] == 2'b11);   // $6000-$7FFF
    wire wr       = rom_area & ~cpu_rw;
    wire [2:0] ra = cpu_addr[14:12];                        // $8xxx = 0 ... $Fxxx = 7
    wire [1:0] rb = cpu_addr[1:0];
    wire [3:0] d  = cpu_dat[3:0];

    // ---------------------------------------------------------------- PAL correction
    wire       hold;
    wire [1:0] step;
    pal_cyc pal (
        .mclk(mclk), .clk(clk), .ppu_rd(ppu_rd), .rst(rst), .pal_fix(map_cfg[6]),
        .count(ctl[0]), .hold(hold), .step(step)
    );

    // counter field: 4 / 8 / 12 / 16 bits
    wire [15:0] fmask = ctl[3] ? 16'h000F : ctl[2] ? 16'h00FF : ctl[1] ? 16'h0FFF : 16'hFFFF;
    wire [15:0] field = cnt & fmask;
    wire [15:0] dec   = (cnt - { 14'd0, step }) & fmask;

    // CHR register: $A000-$D003 -> bank (A14-A12 - 2) * 2 + A1, A0 = high half
    wire [2:0] chr_i = { ra[1:0] - 2'd2, rb[1] };

    always @(negedge mclk) begin
        if (rst) begin
            prg8 <= 6'd0;  prgA <= 6'd0;  prgC <= 6'd0;  ramc <= 2'b11;  mir <= 2'd0;
            rld <= 16'd0;  cnt <= 16'd0;  ctl <= 4'd0;  irq_p <= 1'b0;
            for (i = 0; i < 8; i = i + 1) chr[i] <= 8'd0;
        end else begin
            // ---- IRQ counter, one step per CPU cycle
            if (ctl[0] && !hold) begin
                cnt <= (cnt & ~fmask) | dec;
                if (field < { 14'd0, step })
                    irq_p <= 1'b1;                       // borrow out of the field
            end

            // ---- registers (writes override what the cycle computed)
            if (wr) begin
                case (ra)
                    3'd0: case (rb)                      // $8000-$8003
                              2'd0: prg8[3:0] <= d;
                              2'd1: prg8[5:4] <= d[1:0];
                              2'd2: prgA[3:0] <= d;
                              default: prgA[5:4] <= d[1:0];
                          endcase
                    3'd1: case (rb)                      // $9000-$9003
                              2'd0: prgC[3:0] <= d;
                              2'd1: prgC[5:4] <= d[1:0];
                              2'd2: ramc <= d[1:0];
                              default: ;
                          endcase
                    3'd6: case (rb)                      // $E000-$E003
                              2'd0: rld[3:0]   <= d;
                              2'd1: rld[7:4]   <= d;
                              2'd2: rld[11:8]  <= d;
                              default: rld[15:12] <= d;
                          endcase
                    3'd7: case (rb)                      // $F000-$F003
                              2'd0: begin cnt <= rld;  irq_p <= 1'b0; end
                              2'd1: begin ctl <= d;    irq_p <= 1'b0; end
                              2'd2: mir <= d[1:0];
                              default: ;                 // ADPCM chip: absent
                          endcase
                    default:                             // $A000-$D003: CHR
                        if (rb[0]) chr[chr_i][7:4] <= d;
                        else       chr[chr_i][3:0] <= d;
                endcase
            end
        end
    end

    // ---------------------------------------------------------------- PRG
    always @* begin
        if (ram_area)
            prg_a = { 6'b000000, cpu_addr[12:10] };                 // PRG RAM, 8 KB
        else case (cpu_addr[14:13])
            2'd0: prg_a = { prg8, cpu_addr[12:10] };
            2'd1: prg_a = { prgA, cpu_addr[12:10] };
            2'd2: prg_a = { prgC, cpu_addr[12:10] };
            default: prg_a = { 6'b111111, cpu_addr[12:10] };        // last 8 KB
        endcase
    end
    assign prg_rom = rom_area;
    assign prg_ram = ram_area & ramc[0] & m2;            // disabled: open bus
    assign prg_wr  = ram_area & ramc[0] & ramc[1] & m2 & ~cpu_rw;

    // ---------------------------------------------------------------- CHR
    assign chr_a   = { 1'b0, chr[ppu_addr[12:10]] };
    assign chr_sel = ~ppu_addr[13];
    assign chr_wr  = chr_is_ram & ~ppu_addr[13] & ~ppu_wr;

    // ---------------------------------------------------------------- mirroring
    always @* begin
        case (mir)
            2'd0: ciram_a10 = ppu_addr[11];             // horizontal
            2'd1: ciram_a10 = ppu_addr[10];             // vertical
            2'd2: ciram_a10 = 1'b0;
            default: ciram_a10 = 1'b1;
        endcase
    end
    assign ciram_sel = ppu_addr[13];

    assign irq = irq_p;
endmodule
