// n8-open: PAL correction for CPU-cycle IRQ counters (FME-7, Jaleco
// SS88006), shared by the cores that count CPU cycles from the game's NMI.
//
// For an NTSC game on a PAL console (pal_fix = map_cfg[6], set by the
// menu). As the FDS timer (map_fds.v): in vblank the counter counts only the
// cycles NTSC has between NMI and the pre-render line, then holds until the
// PPU reads again (at most PAL_HOLD_MAX cycles); while the PPU renders it
// counts 16 per 15 cycles (a PAL line has 106 9/16 CPU cycles, NTSC 113 2/3:
// exactly 15/16). This deliberately departs from the real chips; with
// pal_fix = 0, hold is 0 and step is 1 - the counter behaves exactly like
// the chip.
//
// The core decrements its counter by `step` on every CPU cycle in which it
// counts (`count`) and `hold` is 0. `count` must be the core's counter
// enable, so that the 15-cycle phase only advances on counted cycles.

module pal_cyc (
    input        mclk,           // M2 on a clock pin (falling edge)
    input        clk,            // board clock (PPU activity)
    input        ppu_rd,         // /RD
    input        rst,            // 1 while the menu map is active
    input        pal_fix,        // NTSC game on a PAL console
    input        count,          // the core's counter is enabled this cycle
    output       hold,           // do not count this CPU cycle
    output [1:0] step            // count 1, or 2 on every 15th rendering cycle
);
    localparam HOLD_IDLE_CLK = 64;       // 1.28 us without a PPU read: not rendering
    localparam PAL_HOLD_CYC  = 2380;     // 1 PAL line to the NMI (107) + 20 NTSC lines
    localparam PAL_HOLD_MAX  = 5400;     // PAL - NTSC vblank: 50 lines = 5328 cycles

    // ---- rendering = the PPU reads (board clock)
    reg [2:0] rd_s = 3'b111;
    reg [6:0] idle_clk = 7'd0;
    reg       rendering = 1'b0;
    always @(posedge clk) begin
        rd_s <= { rd_s[1:0], ppu_rd };
        if (rd_s[2] & ~rd_s[1]) begin
            idle_clk  <= 7'd0;
            rendering <= 1'b1;
        end else if (idle_clk != HOLD_IDLE_CLK) begin
            idle_clk <= idle_clk + 7'd1;
        end else
            rendering <= 1'b0;
    end

    // ---- frame position and the 15-cycle phase (CPU cycles)
    reg [1:0]  ren_m = 2'b00;
    reg [12:0] vbl = 13'd0;
    reg [3:0]  p15 = 4'd0;               // every 15th counted rendering cycle counts 2
    wire       ren = ren_m[1];
    assign hold = pal_fix & ~ren & (vbl >= PAL_HOLD_CYC) & (vbl < PAL_HOLD_CYC + PAL_HOLD_MAX);
    assign step = (pal_fix && ren && p15 == 4'd14) ? 2'd2 : 2'd1;

    always @(negedge mclk) begin
        if (rst) begin
            ren_m <= 2'b00;  vbl <= 13'd0;  p15 <= 4'd0;
        end else begin
            ren_m <= { ren_m[0], rendering };
            if (ren)
                vbl <= 13'd0;
            else if (vbl != 13'h1FFF)
                vbl <= vbl + 13'd1;
            if (count && !hold && pal_fix && ren)
                p15 <= (p15 == 4'd14) ? 4'd0 : p15 + 4'd1;
        end
    end
endmodule
