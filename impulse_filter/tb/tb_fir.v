`timescale 1ns/1ps

module tb_fir;

    reg                clk;
    reg                rst;
    reg                en;
    reg  signed [15:0] x_in;
    wire signed [15:0] y_out;

    fir dut (
        .clk   (clk),
        .rst   (rst),
        .en    (en),
        .x_in  (x_in),
        .y_out (y_out)
    );

    initial clk = 1'b0;
    always #10 clk = ~clk;

    reg signed [15:0] exp_tap   [0:14];
    reg signed [15:0] sin_500hz [0:19]; // 1 cycle of 500 Hz at fs = 10 kHz (amp 12000)
    reg signed [15:0] noise_2k5;
    integer k, idx, diff, max_y, errors;

    initial begin

        $dumpfile("fir.vcd");
        $dumpvars(0, tb_fir); 
        // Expected impulse response
        exp_tap[0]  = -16'sd118;  exp_tap[1]  = -16'sd133;  exp_tap[2]  =  16'sd0;
        exp_tap[3]  =  16'sd696;  exp_tap[4]  =  16'sd2205; exp_tap[5]  =  16'sd4257;
        exp_tap[6]  =  16'sd6075; exp_tap[7]  =  16'sd6803; exp_tap[8]  =  16'sd6075;
        exp_tap[9]  =  16'sd4257; exp_tap[10] =  16'sd2205; exp_tap[11] =  16'sd696;
        exp_tap[12] =  16'sd0;    exp_tap[13] = -16'sd133;  exp_tap[14] = -16'sd118;

        // 20-sample lookup table for 500 Hz sine wave
        sin_500hz[0]  =  16'sd0;      sin_500hz[1]  =  16'sd3708;
        sin_500hz[2]  =  16'sd7053;   sin_500hz[3]  =  16'sd9708;
        sin_500hz[4]  =  16'sd11413;  sin_500hz[5]  =  16'sd12000;
        sin_500hz[6]  =  16'sd11413;  sin_500hz[7]  =  16'sd9708;
        sin_500hz[8]  =  16'sd7053;   sin_500hz[9]  =  16'sd3708;
        sin_500hz[10] =  16'sd0;      sin_500hz[11] = -16'sd3708;
        sin_500hz[12] = -16'sd7053;   sin_500hz[13] = -16'sd9708;
        sin_500hz[14] = -16'sd11413;  sin_500hz[15] = -16'sd12000;
        sin_500hz[16] = -16'sd11413;  sin_500hz[17] = -16'sd9708;
        sin_500hz[18] = -16'sd7053;   sin_500hz[19] = -16'sd3708;

        errors = 0;
        rst    = 1'b1;
        en     = 1'b0;
        x_in   = 16'sd0;

        // Hold reset for 200 ns
        #200;

        // --- TEST 1: Impulse Response ---
        @(negedge clk);
        rst  = 1'b0;
        en   = 1'b1;
        x_in = 16'sd32767;   // Send impulse for 1 cycle

        @(negedge clk);
        x_in = 16'sd0;       // Drop back to 0

        @(negedge clk);      // Wait 1 extra cycle for 3-cycle pipeline latency

        for (k = 0; k < 15; k = k + 1) begin
            @(negedge clk);
            diff = y_out - exp_tap[k];
            if (diff < 0) diff = -diff;
            $display("Impulse Tap %2d | y_out = %6d | expected = %6d", k, y_out, exp_tap[k]);
            if (diff > 1 || y_out === 16'hxxxx) begin
                $display("FAIL Test 1 at tap %0d!", k);
                errors = errors + 1;
            end
        end

        @(negedge clk);
        if (y_out !== 16'sd0) begin
            $display("FAIL Test 1: Did not return to 0 (got %0d)", y_out);
            errors = errors + 1;
        end else begin
            $display("PASS Test 1: All 15 taps matched and returned to 0.");
        end

        // --- TEST 2: DC Passband (0 Hz, +0.5 -> expect +16383) ---
        x_in = 16'sd16384;
        repeat (20) @(negedge clk);
        if (y_out !== 16'sd16383) begin
            $display("FAIL Test 2: DC output got %0d (expected 16383)", y_out);
            errors = errors + 1;
        end else begin
            $display("PASS Test 2: DC passband passed (y_out = %0d).", y_out);
        end

        // --- TEST 3: Stopband Rejection (2.5 kHz, amp 16384 -> expect within +/-30) ---
        for (k = 0; k < 32; k = k + 1) begin
            case (k % 4)
                0: x_in =  16'sd0;
                1: x_in =  16'sd16384;
                2: x_in =  16'sd0;
                3: x_in = -16'sd16384;
            endcase
            @(negedge clk);
            if (k >= 20) begin
                if (y_out > 16'sd30 || y_out < -16'sd30) begin
                    $display("FAIL Test 3: 2.5 kHz leaked through (y_out = %0d)", y_out);
                    errors = errors + 1;
                end
            end
        end
        $display("PASS Test 3: 2.5 kHz stopband crushed from +/-16384 down to %0d.", y_out);

        // --- TEST 4: Mixed Signal (500 Hz Signal + 2.5 kHz Noise) ---
        max_y = 0;
        for (k = 0; k < 80; k = k + 1) begin
            idx = k % 20;
            case (k % 4)
                0: noise_2k5 =  16'sd0;
                1: noise_2k5 =  16'sd12000;
                2: noise_2k5 =  16'sd0;
                3: noise_2k5 = -16'sd12000;
            endcase
            x_in = sin_500hz[idx] + noise_2k5;
            @(negedge clk);
            if (k >= 40) begin
                if (y_out > max_y) max_y = y_out;
            end
        end

        // 500 Hz passes at ~87% (~10440 peak), while 2.5 kHz noise is erased
        if (max_y < 9500 || max_y > 11500) begin
            $display("FAIL Test 4: Mixed wave peak was %0d (expected ~10440)", max_y);
            errors = errors + 1;
        end else begin
            $display("PASS Test 4: Clean 500 Hz wave recovered (peak = %0d, 2.5 kHz noise removed).", max_y);
        end

        if (errors == 0)
            $display("=== ALL 1 kHz FIR TESTS PASSED ===");
        else
            $display("=== FAILED WITH %0d ERROR(S) ===", errors);

        $finish;
    end

endmodule