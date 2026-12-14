`timescale 1ns/1ps

module tb_spi;
    logic clk;
    logic rst_;
    logic mosi;
    logic miso;
    logic sclk;
    logic cs_;
    logic [1:0] mode;

    logic [7:0] rx_data;
    localparam [7:0] data = 8'b10101010;

    spi_slave uut (
        .clk(clk),
        .rst_(rst_),
        .mosi(mosi),
        .miso(miso),
        .sclk(sclk),
        .cs_(cs_),
        .mode(mode)
    );


    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("tb_spi.vcd");
        $dumpvars(0, tb_spi);

        rst_ = 0;
        cs_ = 1;
        sclk = 0;
        mosi = 0;
        mode = 2'b00;
        #20;
        rst_ = 1;
        #20;

        $display("Sending SPI Mode 0");
        cs_ = 0;
        for (int i = 7; i >= 0; i = i - 1) begin
            mosi = data[i];
            #50;
            sclk = 1;
            rx_data[i] = miso;
            #50;
            sclk = 0;
        end
        $display("Received data: %b", rx_data);
        #200;
        for (int i = 7; i >= 0; i = i - 1) begin
            mosi = data[i];
            #50;
            sclk = 1;
            rx_data[i] = miso;
            #50;
            sclk = 0;
        end
        $display("Received data: %b", rx_data);
        #200;
        cs_ = 1;
        $display("SPI Mode 0 transmission complete");
        #50;


        $display("Sending SPI Mode 1");
        mode = 2'b01;
        cs_ = 0;
        for (int i = 7; i >= 0; i = i - 1) begin
            mosi = data[i];
            #50;
            sclk = 1;
            #50;
            rx_data[i] = miso;
            sclk = 0;
        end
        $display("Received data: %b", rx_data);
        #200;
        for (int i = 7; i >= 0; i = i - 1) begin
            mosi = data[i];
            #50;
            sclk = 1;
            #50;
            rx_data[i] = miso;
            sclk = 0;
        end
        $display("Received data: %b", rx_data);
        #200;
        cs_ = 1;
        $display("SPI Mode 1 transmission complete");
        #50;

        $display("Sending SPI Mode 2");
        mode = 2'b10;
        sclk = 1;
        #20;
        cs_ = 0;
        for (int i = 7; i >= 0; i = i - 1) begin
            mosi = data[i];
            #50;
            sclk = 0;
            rx_data[i] = miso;
            #50;
            sclk = 1;
        end
        $display("Received data: %b", rx_data);
        #200;
        for (int i = 7; i >= 0; i = i - 1) begin
            mosi = data[i];
            #50;
            sclk = 0;
            rx_data[i] = miso;
            #50;
            sclk = 1;
        end
        $display("Received data: %b", rx_data);
        #200;
        cs_ = 1;
        $display("SPI Mode 2 transmission complete");
        #50;

        $display("Sending SPI Mode 3");
        mode = 2'b11;
        cs_ = 0;
        sclk = 1;
        for (int i = 7; i >= 0; i = i - 1) begin
            mosi = data[i];
            #50;
            sclk = 0;
            #50;
            rx_data[i] = miso;
            sclk = 1;
        end
        $display("Received data: %b", rx_data);
        #200;
        for (int i = 7; i >= 0; i = i - 1) begin
            mosi = data[i];
            #50;
            sclk = 0;
            #50;
            rx_data[i] = miso;
            sclk = 1;
        end
        $display("Received data: %b", rx_data);
        #200;
        cs_ = 1;
        $display("SPI Mode 3 transmission complete");
        #50;

        $finish;
    end

endmodule