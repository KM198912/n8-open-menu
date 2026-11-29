// n8-open: Action 53 (iNES mapper 28, homebrew multicart CPLD) for the
// EverDrive N8 clone.
//
// Written from the public documentation (NESdev wiki: Action 53 mapper), not
// from any existing HDL.
//
// $5000-$5FFF  register select: bit 7 = supervisor (1) / user (0), bit 0 =
//              register in the group -> $00, $01, $80, $81
// $8000-$FFFF  value for the selected register (no bus conflicts)
//   $00  CHR: bits 1:0 = 8 KB of the 32 KB CHR RAM (A14-A13); bit 4 = the
//        one-screen half while a one-screen mode is set
//   $01  inner bank: bits 3:0; bit 4 as in $00
//   $80  mode: bits 5:4 outer bank size (32 / 64 / 128 / 256 KB), bits 3:2
//        PRG mode (0, 1: 32 KB; 2: fixed lower half at $8000, the bank at
//        $C000; 3: the bank at $8000, fixed upper half at $C000), bits 1:0
//        nametables (0 one-screen lower, 1 upper, 2 vertical = PPU A10,
//        3 horizontal = PPU A11)
//   $81  outer bank (A22-A15; this board has A18-A14 - 512 KB of PRG)
// Bank (16 KB units, A22-A14) as in the wiki's table: the outer bank gives
// the upper bits, the inner bank the lower ones - in 32 KB mode starting at
// A15 (A14 from the CPU), in the UNROM modes at A14; the size picks how many
// inner bits are used. A fixed half is "accessed as in mode 0 with 32 KB":
// only outer bits, A14 = 0 (lower) or 1 (upper).
// Power-on: the last 16 KB at $C000 (documented) - outer $FF, mode 0 (32 KB,
// outer size 32 KB); the rest is unspecified. The menu map's reset clears to
// this state before every start; the real chip keeps its state on reset.

module map_a53 (
    input         mclk,          // M2 on a clock pin (falling edge)
    input         m2,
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
    reg [1:0] sel   = 2'd0;          // {supervisor, register}
    reg [1:0] chr   = 2'd0;          // $00
    reg [3:0] inner = 4'd0;          // $01
    reg [5:0] mode  = 6'd0;          // $80 bits 5:0
    reg [7:0] outer = 8'hFF;         // $81
    reg       scr   = 1'b0;          // one-screen half (bit 0 of the nametable mode)

    wire rom_area = ~cpu_ce;                                // $8000-$FFFF
    wire ram_area =  cpu_ce & (cpu_addr[14:13] == 2'b11);   // $6000-$7FFF
    wire sel_area =  cpu_ce & (cpu_addr[14:12] == 3'b101);  // $5000-$5FFF
    wire one_scr  = ~mode[1];        // nametable modes 0/1

    always @(negedge mclk) begin
        if (rst) begin
            sel <= 2'd0;  chr <= 2'd0;  inner <= 4'd0;  mode <= 6'd0;  outer <= 8'hFF;  scr <= 1'b0;
        end else if (!cpu_rw) begin
            if (sel_area)
                sel <= { cpu_dat[7], cpu_dat[0] };
            if (rom_area) begin
                case (sel)
                    2'b00: begin
                               chr <= cpu_dat[1:0];
                               if (one_scr) scr <= cpu_dat[4];
                           end
                    2'b01: begin
                               inner <= cpu_dat[3:0];
                               if (one_scr) scr <= cpu_dat[4];
                           end
                    2'b10: begin
                               mode <= cpu_dat[5:0];
                               scr  <= cpu_dat[0];
                           end
                    default: outer <= cpu_dat;
                endcase
            end
        end
    end

    // ---------------------------------------------------------------- PRG
    wire [1:0] size  = mode[5:4];
    wire [1:0] pmode = mode[3:2];
    wire       a14   = cpu_addr[14];
    // fixed half: mode 2 at $8000 (lower half), mode 3 at $C000 (upper half)
    wire       fixed = (pmode == 2'd2 && !a14) || (pmode == 2'd3 && a14);
    wire [8:0] o16   = { outer, 1'b0 };                     // outer -> A22-A15
    // inner bits used: UNROM modes from A14 (size 0: 1 bit ... size 3: 4 bits),
    // 32 KB mode from A15 (size 0: none ... size 3: 3 bits)
    wire [8:0] m16 = (size == 2'd0) ? 9'b000000001 : (size == 2'd1) ? 9'b000000011 :
                     (size == 2'd2) ? 9'b000000111 : 9'b000001111;
    wire [8:0] m32 = m16 & 9'b111111110;                    // bits 1..size (bit 0 = A14)
    reg  [8:0] b16;
    always @* begin
        if (fixed)
            b16 = { outer, a14 };                                         // 32 KB as mode 0
        else if (!pmode[1])
            b16 = (o16 & ~m32) | ({ 4'd0, inner, 1'b0 } & m32) | { 8'd0, a14 };   // 32 KB
        else
            b16 = (o16 & ~m16) | ({ 5'd0, inner } & m16);                 // UNROM bank
        if (ram_area)
            prg_a = { 6'b000000, cpu_addr[12:10] };
        else
            prg_a = { b16[4:0], cpu_addr[13:10] };
    end
    assign prg_rom = rom_area;
    assign prg_ram = 1'b0;           // no PRG RAM
    assign prg_wr  = 1'b0;

    // ---------------------------------------------------------------- CHR (32 KB RAM)
    assign chr_a   = { 4'b0000, chr, ppu_addr[12:10] };
    assign chr_sel = ~ppu_addr[13];
    assign chr_wr  = chr_is_ram & ~ppu_addr[13] & ~ppu_wr;

    // ---------------------------------------------------------------- nametables
    always @* begin
        case ({ mode[1], one_scr ? scr : mode[0] })
            2'b00: ciram_a10 = 1'b0;                // one-screen lower
            2'b01: ciram_a10 = 1'b1;                // one-screen upper
            2'b10: ciram_a10 = ppu_addr[10];        // vertical
            default: ciram_a10 = ppu_addr[11];      // horizontal
        endcase
    end
    assign ciram_sel = ppu_addr[13];

    assign irq = 1'b0;
endmodule
