// n8-open: testbench for Action 53 (map_a53.v), Icarus:
//   iverilog -g2005 -o tb_a53 tb_a53.v ../nrom/*.v
// Bank cases after the wiki's bank output table (outer $06 = %110 so that
// the outer and inner bits are told apart in the 16 KB bank number).
`timescale 1ns/1ps

module tb_a53;
    reg clk = 0;
    always #10 clk = ~clk;

    reg  [15:0] a = 16'h0000;
    reg         rw = 1;
    reg         m2 = 0;
    reg  [7:0]  dout = 8'h00;
    reg         drive = 0;
    wire [7:0]  cpu_dat = drive ? dout : 8'hzz;
    reg  [13:0] pa = 14'h0000;
    reg         ppu_rd = 1, ppu_wr = 1;
    wire [7:0]  ppu_dat;

    wire [8:0] prg_map, chr_map;
    wire prg_ce, prg_oe, prg_we, chr_ce, chr_oe, chr_we, ram_ce, ram_oe, ram_we;
    wire ppu_ciram_ce, ppu_ciram_a10, ppu_dir, ppu_ex, cpu_irq, cpu_exp, max0, max1;

    n8_top #(.MAPPER(28)) dut (
        .cpu_dat(cpu_dat), .cpu_addr(a[14:0]), .cpu_ce(~a[15]), .cpu_rw(rw),
        .cpu_m2(m2), .mclk(m2), .cpu_irq(cpu_irq), .cpu_exp(cpu_exp),
        .ppu_dat(ppu_dat), .ppu_addr(pa), .ppu_rd(ppu_rd), .ppu_wr(ppu_wr),
        .ppu_ciram_ce(ppu_ciram_ce), .ppu_ciram_a10(ppu_ciram_a10),
        .ppu_dir(ppu_dir), .ppu_ex(ppu_ex),
        .prg_map(prg_map), .prg_ce(prg_ce), .prg_oe(prg_oe), .prg_we(prg_we),
        .chr_map(chr_map), .chr_ce(chr_ce), .chr_oe(chr_oe), .chr_we(chr_we),
        .ram_ce(ram_ce), .ram_oe(ram_oe), .ram_we(ram_we),
        .clk(clk), .max0(max0), .max1(max1), .max2(1'b1)
    );

    integer fails = 0, checks = 0;
    reg [8:0] s_prg_map, s_chr;
    reg s_prg_ce, s_ram_ce, s_a10;

    task cycle(input [15:0] addr, input wr, input [7:0] d);
        begin
            m2 = 0; a = addr; rw = ~wr; dout = d; drive = wr;
            #280;
            m2 = 1;
            #240;
            s_prg_map = prg_map; s_prg_ce = prg_ce; s_ram_ce = ram_ce;
            s_a10 = ppu_ciram_a10; s_chr = chr_map;
            #40;
            m2 = 0;
            #10;
            drive = 0;
        end
    endtask
    task rd(input [15:0] addr);  begin cycle(addr, 0, 8'h00); end endtask
    task wr(input [15:0] addr, input [7:0] d);  begin cycle(addr, 1, d); rd(16'h0000); end endtask
    task reg_w(input [7:0] idx, input [7:0] v);  begin wr(16'h4400, idx); wr(16'h4401, v); end endtask
    // select a register at $5xxx, write its value at $8000-$FFFF
    task a53(input [7:0] r, input [7:0] v);  begin wr(16'h5123, r); wr(16'hA5A5, v); end endtask

    task check(input [255:0] what, input [31:0] got, input [31:0] want);
        begin
            checks = checks + 1;
            if (got !== want) begin
                fails = fails + 1;
                $display("FAIL %0s: got %0d want %0d", what, got, want);
            end
        end
    endtask
    // 16 KB bank at $8000 and at $C000
    task banks(input [4:0] b8, input [4:0] bc, input [255:0] what);
        begin
            rd(16'h8123); check({what, " $8000"}, s_prg_map[8:4], b8);
            check({what, " $8000 /CE"}, s_prg_ce, 0);
            rd(16'hFFFC); check({what, " $C000"}, s_prg_map[8:4], bc);
        end
    endtask
    task a10_at(input [13:0] addr, input want, input [255:0] what);
        begin pa = addr; #20; rd(16'h0000); check(what, s_a10, want); end
    endtask
    task setup;
        begin
            force dut.osmap.map_idx = 8'hFF; rd(16'h0000); release dut.osmap.map_idx;
            reg_w(8'h84, 8'h1F);                 // 512 KB PRG (32 x 16 KB)
            reg_w(8'h85, 8'h83);                 // 32 KB CHR RAM
            reg_w(8'h86, 8'h00);
            reg_w(8'h83, 8'd28);
        end
    endtask

    initial begin
        repeat (20) rd(16'h0000);
        reg_w(8'h88, 8'h00);
        setup;

        banks(5'd30, 5'd31, "power-on: the last 16 KB at $C000");
        rd(16'h6000); check("no PRG RAM at $6000", s_ram_ce, 0);

        a53(8'h81, 8'h06);                       // outer $06: 16 KB bank %1100
        a53(8'h80, 8'h00);                       // 32 KB mode, outer size 32 KB
        banks(5'd12, 5'd13, "mode $00 (32K / 32K): oooooooo0 / oooooooo1");
        a53(8'h01, 8'h0F);
        banks(5'd12, 5'd13, "mode $00: inner ignored (size 32K)");
        a53(8'h80, 8'h10);                       // 32 KB mode, size 64 KB
        a53(8'h01, 8'h01);
        banks(5'd14, 5'd15, "mode $10 (32K / 64K): oooooooi0 / oooooooi1, inner 1");
        a53(8'h01, 8'h00);
        banks(5'd12, 5'd13, "mode $10: inner 0");
        a53(8'h80, 8'h30);                       // 32 KB mode, size 256 KB
        a53(8'h01, 8'h05);
        banks(5'd10, 5'd11, "mode $30 (32K / 256K): inner 5 -> A17-A15");
        a53(8'h80, 8'h0C);                       // UNROM (#2), size 32 KB
        a53(8'h01, 8'h01);
        banks(5'd13, 5'd13, "mode $0C (fixed $C000, 32K): ooooooooi / oooooooo1");
        a53(8'h01, 8'h00);
        banks(5'd12, 5'd13, "mode $0C: inner 0");
        a53(8'h80, 8'h1C);                       // UNROM (#2), size 64 KB
        a53(8'h01, 8'h03);
        banks(5'd15, 5'd13, "mode $1C (fixed $C000, 64K): oooooooii / oooooooo1");
        a53(8'h80, 8'h08);                       // UNROM (#180), size 32 KB
        a53(8'h01, 8'h01);
        banks(5'd12, 5'd13, "mode $08 (fixed $8000, 32K): oooooooo0 / ooooooooi");
        a53(8'h80, 8'h38);                       // UNROM (#180), size 256 KB
        a53(8'h01, 8'h0A);
        banks(5'd12, 5'd10, "mode $38 (fixed $8000, 256K): fixed lower / inner $A");
        a53(8'h80, 8'h18);
        a53(8'h01, 8'h03);
        banks(5'd12, 5'd15, "mode $18 (fixed $8000, 64K): oooooooo0 / oooooooii");

        // ---- CHR RAM bank
        a53(8'h00, 8'h03);
        pa = 14'h1C00; #20; rd(16'h0000);
        check("$00 = 3: CHR RAM bank 3 of 32 KB", s_chr[8:3], 6'd3);

        // ---- nametables
        a53(8'h80, 8'h02);
        a10_at(14'h2400, 1, "mode NT 2: vertical ($2400 -> A10)");
        a53(8'h80, 8'h03);
        a10_at(14'h2400, 0, "mode NT 3: horizontal ($2400 -> 0)");
        a10_at(14'h2800, 1, "mode NT 3: horizontal ($2800 -> 1)");
        a53(8'h00, 8'h10);
        a10_at(14'h2800, 1, "H/V mode: $00 bit 4 ignored");
        a53(8'h80, 8'h00);
        a10_at(14'h2C00, 0, "mode NT 0: one-screen lower");
        a53(8'h00, 8'h10);
        a10_at(14'h2000, 1, "one-screen: $00 bit 4 = 1 -> upper");
        a53(8'h01, 8'h00);
        a10_at(14'h2000, 0, "one-screen: $01 bit 4 = 0 -> lower");
        a53(8'h80, 8'h01);
        a10_at(14'h2400, 1, "mode NT 1: one-screen upper");

        // ---- register select: only bit 7 and bit 0 count
        wr(16'h5FFF, 8'h7E);                     // = user register $00
        wr(16'h8000, 8'h02);
        pa = 14'h0000; #20; rd(16'h0000);
        check("select $7E = register $00 (bits 7, 0)", s_chr[8:3], 6'd2);

        // ---- back to the menu
        setup;
        banks(5'd30, 5'd31, "menu: power-on state again");

        $display("tb_a53: %0d checks, %0d failed", checks, fails);
        if (fails == 0) $display("PASS");
        $finish;
    end
endmodule
