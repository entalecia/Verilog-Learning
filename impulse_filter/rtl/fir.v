`timescale 1ns/1ps

module fir (
    input  wire               clk,    
    input  wire               rst,    
    input  wire               en,     
    input  wire signed [15:0] x_in, // Q1.15
    output reg  signed [15:0] y_out   // Q1.15
);

    // 15-tap 1 kHz LPF coefficients
    localparam signed [15:0] TAP0  = -16'sd118;
    localparam signed [15:0] TAP1  = -16'sd133;
    localparam signed [15:0] TAP2  =  16'sd0;
    localparam signed [15:0] TAP3  =  16'sd696;
    localparam signed [15:0] TAP4  =  16'sd2205;
    localparam signed [15:0] TAP5  =  16'sd4257;
    localparam signed [15:0] TAP6  =  16'sd6075;
    localparam signed [15:0] TAP7  =  16'sd6803;
    localparam signed [15:0] TAP8  =  16'sd6075;
    localparam signed [15:0] TAP9  =  16'sd4257;
    localparam signed [15:0] TAP10 =  16'sd2205;
    localparam signed [15:0] TAP11 =  16'sd696;
    localparam signed [15:0] TAP12 =  16'sd0;
    localparam signed [15:0] TAP13 = -16'sd133;
    localparam signed [15:0] TAP14 = -16'sd118;

    // 15-sample shift register
    reg signed [15:0] x [0:14];

    // 32-bit signed product Q2.30
    reg signed [31:0] prod [0:14];

    integer i;

    // New sample when en == 1
    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 15; i = i + 1)
                x[i] <= 16'sd0;
        end else if (en) begin
            x[0] <= x_in;
            for (i = 1; i < 15; i = i + 1)
                x[i] <= x[i-1];
        end
    end

    
    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 15; i = i + 1)
                prod[i] <= 32'sd0;
        end else if (en) begin
            prod[0]  <= x[0]  * TAP0;
            prod[1]  <= x[1]  * TAP1;
            prod[2]  <= x[2]  * TAP2;
            prod[3]  <= x[3]  * TAP3;
            prod[4]  <= x[4]  * TAP4;
            prod[5]  <= x[5]  * TAP5;
            prod[6]  <= x[6]  * TAP6;
            prod[7]  <= x[7]  * TAP7;
            prod[8]  <= x[8]  * TAP8;
            prod[9]  <= x[9]  * TAP9;
            prod[10] <= x[10] * TAP10;
            prod[11] <= x[11] * TAP11;
            prod[12] <= x[12] * TAP12;
            prod[13] <= x[13] * TAP13;
            prod[14] <= x[14] * TAP14;
        end
    end

    wire signed [35:0] sum_all;
    wire signed [35:0] sum_scaled;

    assign sum_all = prod[0]  + prod[1]  + prod[2]  + prod[3]  + prod[4]
                   + prod[5]  + prod[6]  + prod[7]  + prod[8]  + prod[9]
                   + prod[10] + prod[11] + prod[12] + prod[13] + prod[14];

    assign sum_scaled = sum_all >>> 15;

    always @(posedge clk) begin
        if (rst) begin
            y_out <= 16'sd0;
        end else if (en) begin
            if (sum_scaled > 36'sd32767)
                y_out <= 16'sh7FFF;
            else if (sum_scaled < -36'sd32768)
                y_out <= 16'sh8000;
            else
                y_out <= sum_scaled[15:0];
        end
    end

endmodule