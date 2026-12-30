`timescale 1ns/1ps

module tb_iir;

    reg                clk;
    reg                rst;
    reg                en;
    reg  signed [15:0] x_in;
    wire signed [15:0] y_out;

    iir dut (
        .clk   (clk),
        .rst   (rst),
        .en    (en),
        .x_in  (x_in),
        .y_out (y_out)
    );

    // 50 MHz system clock (20 ns period)
    initial clk = 1'b0;
    always #10 clk = ~clk;

    reg signed [15:0] exp_h     [0:7];
    reg signed [15:0] sin_500hz [0:19];
    reg signed [15:0] noise_2k5;
    integer k, idx, diff, abs_y, max_y, errors;

    initial begin
        $dumpfile("iir.vcd");
        $dumpvars(0, tb_iir); 
        // Expected impulse response (matches Python calc_iir_coeffs.py exactly)
        exp_h[0] =  16'sd2209;
        exp_h[1] =  16'sd6944;
        exp_h[2] =  16'sd9235;
        exp_h[3] =  16'sd7689;
        exp_h[4] =  16'sd4976;
        exp_h[5] =  16'sd2513;
        exp_h[6] =  16'sd818;
        exp_h[7] = -16'sd103;

        // Same 500 Hz sine table at fs = 10 kHz (amplitude 12000)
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

        // --- TEST 1: Impulse Response (1-cycle latency) ---
        @(negedge clk);
        rst  = 1'b0;
        en   = 1'b1;
        x_in = 16'sd32767;   // Drive x[0] = +0.99997

        @(negedge clk);      // Rising Edge 1 finished -> y_out now holds h[0]
        x_in = 16'sd0;       // Drop back to 0

        for (k = 0; k < 8; k = k + 1) begin
            diff = y_out - exp_h[k];
            if (diff < 0) diff = -diff;
            $display("Impulse n=%2d | y_out = %6d | expected = %6d", k, y_out, exp_h[k]);
            if (diff > 1 || y_out === 16'hxxxx) begin
                $display("FAIL Test 1 at sample %0d!", k);
                errors = errors + 1;
            end
            @(negedge clk);
        end

        // Wait 25 more samples and verify impulse decays stably near 0 (limit cycle ~ -2)
        repeat (25) @(negedge clk);
        if (y_out > 16'sd10 || y_out < -16'sd10) begin
            $display("FAIL Test 1: Impulse did not decay stably (got %0d)", y_out);
            errors = errors + 1;
        end else begin
            $display("PASS Test 1: Impulse matched all 8 samples and decayed to %0d.", y_out);
        end

        // --- TEST 2: DC Passband (0 Hz, +16384 -> expect ~16381-16384) ---
        x_in = 16'sd16384;
        repeat (40) @(negedge clk);
        if (y_out < 16'sd16379 || y_out > 16'sd16385) begin
            $display("FAIL Test 2: DC output got %0d (expected ~16381-16384)", y_out);
            errors = errors + 1;
        end else begin
            $display("PASS Test 2: DC passband settled at %0d (tiny floor offset from >>> 14).", y_out);
        end

        // --- TEST 3: Stopband Rejection (2.5 kHz, amp 16384 -> sampled peak ~1530) ---
        max_y = 0;
        for (k = 0; k < 48; k = k + 1) begin
            case (k % 4)
                0: x_in =  16'sd0;
                1: x_in =  16'sd16384;
                2: x_in =  16'sd0;
                3: x_in = -16'sd16384;
            endcase
            @(negedge clk);
            if (k >= 28) begin
                abs_y = (y_out < 0) ? -y_out : y_out;
                if (abs_y > max_y) max_y = abs_y;
            end
        end
        if (max_y < 1400 || max_y > 1650) begin
            $display("FAIL Test 3: 2.5 kHz peak was %0d (expected ~1530)", max_y);
            errors = errors + 1;
        end else begin
            $display("PASS Test 3: 2.5 kHz stopband attenuated from +/-16384 to peak %0d (-19.6 dB).", max_y);
        end

        // --- TEST 4: Mixed Signal (500 Hz + 2.5 kHz, input peak 24000) ---
        max_y = 0;
        for (k = 0; k < 100; k = k + 1) begin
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

        // 500 Hz passes at ~97.3% (~11675) + tiny 2.5 kHz residual (~1121 max) -> ~12729 peak
        if (max_y < 11500 || max_y > 13500) begin
            $display("FAIL Test 4: Mixed wave peak was %0d (expected ~12729)", max_y);
            errors = errors + 1;
        end else begin
            $display("PASS Test 4: 500 Hz recovered (peak %0d vs 24000 input peak).", max_y);
        end

        if (errors == 0)
            $display("=== ALL 1 kHz IIR TESTS PASSED ===");
        else
            $display("=== FAILED WITH %0d ERROR(S) ===", errors);

        $finish;
    end

endmodule