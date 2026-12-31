`timescale 1ns/1ps

module fft8_top (
    input  clk,
    input  rst,
    input  en,
    input  valid_in,
    // 8 Complex Inputs (Q1.15)
    input  signed [15:0] x0_re, x0_im, x1_re, x1_im,
    input  signed [15:0] x2_re, x2_im, x3_re, x3_im,
    input  signed [15:0] x4_re, x4_im, x5_re, x5_im,
    input  signed [15:0] x6_re, x6_im, x7_re, x7_im,
    // 8 Complex Outputs (Q1.15)
    output reg valid_out,
    output signed [15:0] y0_re, y0_im, y1_re, y1_im,
    output signed [15:0] y2_re, y2_im, y3_re, y3_im,
    output signed [15:0] y4_re, y4_im, y5_re, y5_im,
    output signed [15:0] y6_re, y6_im, y7_re, y7_im
);

    // 4 Twiddle Factors in Q2.14
    localparam signed [15:0] W0_RE =  16'sd16384, W0_IM =  16'sd0;      //  1
    localparam signed [15:0] W1_RE =  16'sd11585, W1_IM = -16'sd11585;  //  0.7071 - j0.7071
    localparam signed [15:0] W2_RE =  16'sd0,     W2_IM = -16'sd16384;  // -j
    localparam signed [15:0] W3_RE = -16'sd11585, W3_IM = -16'sd11585;  // -0.7071 - j0.7071

    // Wires between Stage 1 -> Stage 2
    wire signed [15:0] s1_0_re, s1_0_im, s1_1_re, s1_1_im;
    wire signed [15:0] s1_2_re, s1_2_im, s1_3_re, s1_3_im;
    wire signed [15:0] s1_4_re, s1_4_im, s1_5_re, s1_5_im;
    wire signed [15:0] s1_6_re, s1_6_im, s1_7_re, s1_7_im;

    // Wires between Stage 2 -> Stage 3
    wire signed [15:0] s2_0_re, s2_0_im, s2_1_re, s2_1_im;
    wire signed [15:0] s2_2_re, s2_2_im, s2_3_re, s2_3_im;
    wire signed [15:0] s2_4_re, s2_4_im, s2_5_re, s2_5_im;
    wire signed [15:0] s2_6_re, s2_6_im, s2_7_re, s2_7_im;

    // Track valid_in across the 3 registered stages
    reg v1, v2;
    always @(posedge clk) begin
        if (rst) begin
            v1        <= 1'b0;
            v2        <= 1'b0;
            valid_out <= 1'b0;
        end else if (en) begin
            v1        <= valid_in;
            v2        <= v1;
            valid_out <= v2;
        end
    end

    // Stage 1
    butterfly bf1_0 (
        .clk (clk),     .rst (rst),     .en (en),
        .a_re(x0_re),   .a_im(x0_im),
        .b_re(x4_re),   .b_im(x4_im),
        .w_re(W0_RE),   .w_im(W0_IM),
        .x_re(s1_0_re), .x_im(s1_0_im),
        .y_re(s1_1_re), .y_im(s1_1_im)
    );
    butterfly bf1_1 (
        .clk (clk),     .rst (rst),     .en (en),
        .a_re(x2_re),   .a_im(x2_im),
        .b_re(x6_re),   .b_im(x6_im),
        .w_re(W0_RE),   .w_im(W0_IM),
        .x_re(s1_2_re), .x_im(s1_2_im),
        .y_re(s1_3_re), .y_im(s1_3_im)
    );
    butterfly bf1_2 (
        .clk (clk),     .rst (rst),     .en (en),
        .a_re(x1_re),   .a_im(x1_im),
        .b_re(x5_re),   .b_im(x5_im),
        .w_re(W0_RE),   .w_im(W0_IM),
        .x_re(s1_4_re), .x_im(s1_4_im),
        .y_re(s1_5_re), .y_im(s1_5_im)
    );
    butterfly bf1_3 (
        .clk (clk),     .rst (rst),     .en (en),
        .a_re(x3_re),   .a_im(x3_im),
        .b_re(x7_re),   .b_im(x7_im),
        .w_re(W0_RE),   .w_im(W0_IM),
        .x_re(s1_6_re), .x_im(s1_6_im),
        .y_re(s1_7_re), .y_im(s1_7_im)
    );


    // Stage 2
    butterfly bf2_0 (
        .clk (clk),     .rst (rst),     .en (en),
        .a_re(s1_0_re), .a_im(s1_0_im),
        .b_re(s1_2_re), .b_im(s1_2_im),
        .w_re(W0_RE),   .w_im(W0_IM),
        .x_re(s2_0_re), .x_im(s2_0_im),
        .y_re(s2_2_re), .y_im(s2_2_im)
    );
    butterfly bf2_1 (
        .clk (clk),     .rst (rst),     .en (en),
        .a_re(s1_1_re), .a_im(s1_1_im),
        .b_re(s1_3_re), .b_im(s1_3_im),
        .w_re(W2_RE),   .w_im(W2_IM),
        .x_re(s2_1_re), .x_im(s2_1_im),
        .y_re(s2_3_re), .y_im(s2_3_im)
    );
    butterfly bf2_2 (
        .clk (clk),     .rst (rst),     .en (en),
        .a_re(s1_4_re), .a_im(s1_4_im),
        .b_re(s1_6_re), .b_im(s1_6_im),
        .w_re(W0_RE),   .w_im(W0_IM),
        .x_re(s2_4_re), .x_im(s2_4_im),
        .y_re(s2_6_re), .y_im(s2_6_im)
    );
    butterfly bf2_3 (
        .clk (clk),     .rst (rst),     .en (en),
        .a_re(s1_5_re), .a_im(s1_5_im),
        .b_re(s1_7_re), .b_im(s1_7_im),
        .w_re(W2_RE),   .w_im(W2_IM),
        .x_re(s2_5_re), .x_im(s2_5_im),
        .y_re(s2_7_re), .y_im(s2_7_im)
    );


    // Stage 3
    butterfly bf3_0 (
        .clk (clk),     .rst (rst),     .en (en),
        .a_re(s2_0_re), .a_im(s2_0_im),
        .b_re(s2_4_re), .b_im(s2_4_im),
        .w_re(W0_RE),   .w_im(W0_IM),
        .x_re(y0_re), .x_im(y0_im),
        .y_re(y4_re), .y_im(y4_im)
    );

    butterfly bf3_1 (
        .clk (clk),     .rst (rst),     .en (en),
        .a_re(s2_1_re), .a_im(s2_1_im),
        .b_re(s2_5_re), .b_im(s2_5_im),
        .w_re(W1_RE),   .w_im(W1_IM),
        .x_re(y1_re), .x_im(y1_im),
        .y_re(y5_re), .y_im(y5_im)
    );

    butterfly bf3_2 (
        .clk (clk),     .rst (rst),     .en (en),
        .a_re(s2_2_re), .a_im(s2_2_im),
        .b_re(s2_6_re), .b_im(s2_6_im),
        .w_re(W2_RE),   .w_im(W2_IM),
        .x_re(y2_re), .x_im(y2_im),
        .y_re(y6_re), .y_im(y6_im)
    );

    butterfly bf3_3 (
        .clk (clk),     .rst (rst),     .en (en),
        .a_re(s2_3_re), .a_im(s2_3_im),
        .b_re(s2_7_re), .b_im(s2_7_im),
        .w_re(W3_RE),   .w_im(W3_IM),
        .x_re(y3_re), .x_im(y3_im),
        .y_re(y7_re), .y_im(y7_im)
    );
    
endmodule