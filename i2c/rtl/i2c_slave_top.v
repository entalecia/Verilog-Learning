module i2c_slave_top (
    input  wire       clk,
    input  wire       rst_,
    input  wire       scl,
    inout  wire       sda,
    output wire [7:0] rx_data,
    output wire       rx_valid
);
    wire sda_in;
    wire sda_oe;

    assign sda_in = sda;
    assign sda    = sda_oe ? 1'b0 : 1'bz;

    i2c_slave #(.SLAVE_ADDR(7'b0101010)) u_slave (
        .clk      (clk),
        .rst_     (rst_),
        .scl      (scl),
        .sda_in   (sda_in),
        .sda_oe   (sda_oe),
        .tx_data  (rx_data),
        .rx_data  (rx_data),
        .rx_valid (rx_valid)
    );
endmodule