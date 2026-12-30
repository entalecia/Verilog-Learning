module butterfly (
    input clk,
    input rst,
    input en,
    input signed [15:0] a_re, a_im, // Q1.15
    input signed [15:0] b_re, b_im, // Q1.15
    input signed [15:0] w_re, w_im, // Q2.14
    output reg signed [15:0] x_re, x_im, y_re, y_im // Q1.15
);

    // Q1.15 * Q2.14 -> Q3.29
    wire signed [31:0] wb_re_full = b_re * w_re - b_im * w_im;
    wire signed [31:0] wb_im_full = b_re * w_im + b_im * w_re;

    // Back to Q1.15
    wire signed [18:0] wb_re = wb_re_full >>> 14;
    wire signed [18:0] wb_im = wb_im_full >>> 14;

    wire signed [19:0] x_re_s = (a_re + wb_re) >>> 1;
    wire signed [19:0] y_re_s = (a_re - wb_re) >>> 1;
    wire signed [19:0] x_im_s = (a_im + wb_im) >>> 1;
    wire signed [19:0] y_im_s = (a_im - wb_im) >>> 1;

    reg signed [15:0] x_re_next, x_im_next, y_re_next, y_im_next;
    always @(*) begin
        if (x_re_s > 20'sd32767)
            x_re_next = 16'sd32767;
        else if (x_re_s < -20'sd32768)
            x_re_next = -16'sd32768;
        else
            x_re_next = x_re_s[15:0];

        if (x_im_s > 20'sd32767)
            x_im_next = 16'sd32767;
        else if (x_im_s < -20'sd32768)
            x_im_next = -16'sd32768;
        else
            x_im_next = x_im_s[15:0];

        if (y_re_s > 20'sd32767)
            y_re_next = 16'sd32767;
        else if (y_re_s < -20'sd32768)
            y_re_next = -16'sd32768;
        else
            y_re_next = y_re_s[15:0];

        if (y_im_s > 20'sd32767)
            y_im_next = 16'sd32767;
        else if (y_im_s < -20'sd32768)
            y_im_next = -16'sd32768;
        else
            y_im_next = y_im_s[15:0];
    end

    always @(posedge clk) begin
        if (rst) begin
            x_re <= 16'sh0;
            x_im <= 16'sh0;
            y_re <= 16'sh0;
            y_im <= 16'sh0;
        end else if (en) begin
            x_re <= x_re_next;
            x_im <= x_im_next;
            y_re <= y_re_next;
            y_im <= y_im_next;
        end
    end

endmodule