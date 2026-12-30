module iir (
    input clk,
    input rst,
    input en,
    input signed [15:0] x_in, // Q1.15
    output reg signed [15:0] y_out // Q1.15
);

//Q2.14 coefficients
localparam signed [15:0] B0 =  16'sd1105;
localparam signed [15:0] B1 =  16'sd2210;
localparam signed [15:0] B2 =  16'sd1105;
localparam signed [15:0] A1 = -16'sd18727;
localparam signed [15:0] A2 =  16'sd6763;

wire signed [15:0] x0;
reg signed [15:0] x1, x2;
reg signed [15:0] y1, y2;
reg signed [15:0] y_next;

assign x0 = x_in;

// Q 1.15 * Q2.14 = Q3.29
wire signed [31:0] product_b0 = B0 * x0;
wire signed [31:0] product_b1 = B1 * x1;
wire signed [31:0] product_b2 = B2 * x2;
wire signed [31:0] product_a1 = A1 * y1;
wire signed [31:0] product_a2 = A2 * y2;

wire signed [35:0] sum, sum_scaled;

assign sum = product_b0 + product_b1 + product_b2 - product_a1 - product_a2;
assign sum_scaled = sum >>> 14; // Q3.29 -> Q1.15

always @(posedge clk) begin
    if (rst) begin
        x1 <= 0;
        x2 <= 0;
        y1 <= 0;
        y2 <= 0;
        y_out <= 0;
    end else if (en) begin
        x1 <= x0;
        x2 <= x1;
        y2 <= y1;
        y1 <= y_next;
        y_out <= y_next;
    end
end

always @(*) begin
    if (sum_scaled > 36'sd32767) 
        y_next = 16'sd32767;
    else if (sum_scaled < -36'sd32768)
        y_next = -16'sd32768;
    else
        y_next = sum_scaled[15:0];
end

endmodule