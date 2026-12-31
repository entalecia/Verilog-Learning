`timescale 1ns/1ps

module tb_fft8;

    // 1. Testbench signals (regs drive DUT inputs, wires probe DUT outputs)
    reg                clk, rst, en, valid_in;
    reg  signed [15:0] x0_re, x0_im, x1_re, x1_im, x2_re, x2_im, x3_re, x3_im;
    reg  signed [15:0] x4_re, x4_im, x5_re, x5_im, x6_re, x6_im, x7_re, x7_im;

    wire               valid_out;
    wire signed [15:0] y0_re, y0_im, y1_re, y1_im, y2_re, y2_im, y3_re, y3_im;
    wire signed [15:0] y4_re, y4_im, y5_re, y5_im, y6_re, y6_im, y7_re, y7_im;

    // 2. Plug your FFT chip into the testbench
    fft8_top dut (
        .clk(clk), .rst(rst), .en(en), .valid_in(valid_in),
        .x0_re(x0_re), .x0_im(x0_im), .x1_re(x1_re), .x1_im(x1_im),
        .x2_re(x2_re), .x2_im(x2_im), .x3_re(x3_re), .x3_im(x3_im),
        .x4_re(x4_re), .x4_im(x4_im), .x5_re(x5_re), .x5_im(x5_im),
        .x6_re(x6_re), .x6_im(x6_im), .x7_re(x7_re), .x7_im(x7_im),
        .valid_out(valid_out),
        .y0_re(y0_re), .y0_im(y0_im), .y1_re(y1_re), .y1_im(y1_im),
        .y2_re(y2_re), .y2_im(y2_im), .y3_re(y3_re), .y3_im(y3_im),
        .y4_re(y4_re), .y4_im(y4_im), .y5_re(y5_re), .y5_im(y5_im),
        .y6_re(y6_re), .y6_im(y6_im), .y7_re(y7_re), .y7_im(y7_im)
    );

    // 3. 50 MHz Clock Generator (flips every 10 ns -> 20 ns period)
    initial clk = 1'b0;
    always #10 clk = ~clk;

    integer errors;

    // 4. Helper Task A: Grade a single frequency bin (allows +/-2 rounding error)
    task check_bin;
        input integer       bin_idx;
        input signed [15:0] got_re, got_im;
        input signed [15:0] exp_re, exp_im;
        integer d_re, d_im;
        begin
            d_re = got_re - exp_re;
            if (d_re < 0) d_re = -d_re;

            d_im = got_im - exp_im;
            if (d_im < 0) d_im = -d_im;

            $display("  Bin %0d | got = (%6d, %6d) | exp = (%6d, %6d)",
                     bin_idx, got_re, got_im, exp_re, exp_im);

            if (d_re > 2 || d_im > 2 || got_re === 16'hxxxx || got_im === 16'hxxxx) begin
                $display("  FAIL at Bin %0d!", bin_idx);
                errors = errors + 1;
            end
        end
    endtask

    // 5. Helper Task B: Push 8 real samples in, wait 3 clocks, check all 8 bins
    task run_real_test;
        input signed [15:0] in0, in1, in2, in3, in4, in5, in6, in7;
        input signed [15:0] e0,  e1,  e2,  e3,  e4,  e5,  e6,  e7;
        begin
            // Cycle 0 (negedge): Put the 8 samples on the wires and raise valid_in
            @(negedge clk);
            valid_in = 1'b1;
            x0_re = in0; x1_re = in1; x2_re = in2; x3_re = in3;
            x4_re = in4; x5_re = in5; x6_re = in6; x7_re = in7;
            x0_im = 0;   x1_im = 0;   x2_im = 0;   x3_im = 0;
            x4_im = 0;   x5_im = 0;   x6_im = 0;   x7_im = 0;

            // Cycle 1 (negedge): Stage 1 just captured the frame -> drop valid_in
            @(negedge clk);
            valid_in = 1'b0;

            // Cycles 2 & 3 (negedge): Wait for Stage 2 and Stage 3 to finish
            repeat (2) @(negedge clk);

            // valid_out MUST be high on this exact clock cycle
            if (valid_out !== 1'b1) begin
                $display("  FAIL: valid_out was not HIGH after 3 cycles!");
                errors = errors + 1;
            end

            // Check all 8 frequency bins (expected imaginary part is 0 for all 4 tests)
            check_bin(0, y0_re, y0_im, e0, 16'sd0);
            check_bin(1, y1_re, y1_im, e1, 16'sd0);
            check_bin(2, y2_re, y2_im, e2, 16'sd0);
            check_bin(3, y3_re, y3_im, e3, 16'sd0);
            check_bin(4, y4_re, y4_im, e4, 16'sd0);
            check_bin(5, y5_re, y5_im, e5, 16'sd0);
            check_bin(6, y6_re, y6_im, e6, 16'sd0);
            check_bin(7, y7_re, y7_im, e7, 16'sd0);
        end
    endtask

    // 6. Main Test Sequence
    initial begin
        $dumpfile("fft.vcd");
        $dumpvars(0, tb_fft8);

        errors   = 0;
        rst      = 1'b1;
        en       = 1'b0;
        valid_in = 1'b0;
        x0_re = 0; x0_im = 0; x1_re = 0; x1_im = 0;
        x2_re = 0; x2_im = 0; x3_re = 0; x3_im = 0;
        x4_re = 0; x4_im = 0; x5_re = 0; x5_im = 0;
        x6_re = 0; x6_im = 0; x7_re = 0; x7_im = 0;

        // Hold reset for 200 ns (clears Vivado's 100 ns startup reset in timing sim)
        #200;
        @(negedge clk);
        rst = 1'b0;
        en  = 1'b1;

        $display("--- TEST 1: DC Signal (Only Bin 0 = 16384) ---");
        run_real_test(16384, 16384, 16384, 16384, 16384, 16384, 16384, 16384,
                      16384,     0,     0,     0,     0,     0,     0,     0);

        $display("--- TEST 2: Impulse (All 8 Bins = 2048) ---");
        run_real_test(16384,     0,     0,     0,     0,     0,     0,     0,
                       2048,  2048,  2048,  2048,  2048,  2048,  2048,  2048);

        $display("--- TEST 3: Bin-2 Cosine (Spikes at Bin 2 & Bin 6 = 8192) ---");
        run_real_test(16384,     0,-16384,     0, 16384,     0,-16384,     0,
                          0,     0,  8192,     0,     0,     0,  8192,     0);

        $display("--- TEST 4: Bin-1 Cosine (Exercises W1 & W3 -> Bin 1 & 7 = 8192) ---");
        run_real_test(16384, 11585,     0,-11585,-16384,-11585,     0, 11585,
                          0,  8192,     0,     0,     0,     0,     0,  8192);

        if (errors == 0)
            $display("=== ALL 8-POINT FFT TESTS PASSED ===");
        else
            $display("=== FAILED WITH %0d ERROR(S) ===", errors);

        $finish;
    end

endmodule