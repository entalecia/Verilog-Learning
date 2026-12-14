module spi_slave( 
    input logic clk,
    input logic rst_,
    input logic mosi,
    output logic miso,
    input logic sclk,
    input logic cs_,
    input logic [1:0] mode
);

    logic CPOL, CPHA;
    logic prev_sclk, prev_cs_;
    logic sclk_rising_edge, sclk_falling_edge;
    logic cs_rising_edge, cs_falling_edge;
    logic leading_edge, trailing_edge;
    logic sample_edge, shift_edge;
    logic [3:0] bit_count;

    logic [7:0] tx_shift;
    logic [7:0] tx_count;
    logic [7:0] rx_shift;
    
    assign CPOL = mode[1];
    assign CPHA = mode[0];

    always_ff @(posedge clk or negedge rst_) begin
        if (!rst_) begin
            prev_sclk <= 0;
            prev_cs_ <= 1;
        end else begin
            prev_sclk <= sclk;
            prev_cs_ <= cs_;
        end
    end

    assign sclk_rising_edge = (sclk & ~prev_sclk);
    assign sclk_falling_edge = (~sclk & prev_sclk);

    assign cs_falling_edge = (~cs_ & prev_cs_);
    assign cs_rising_edge = (cs_ & ~prev_cs_);

    assign leading_edge = (CPOL) ? sclk_falling_edge : sclk_rising_edge;
    assign trailing_edge = (CPOL) ? sclk_rising_edge : sclk_falling_edge;

    assign sample_edge = (CPHA) ? trailing_edge : leading_edge;
    assign shift_edge = (CPHA) ? leading_edge : trailing_edge;

    assign miso = (!cs_) ? tx_shift[7] : 1'bz;

    always_ff @(posedge clk or negedge rst_) begin
        if (!rst_) begin
            bit_count <= 0;
            tx_shift <= 8'd20;
            tx_count <= 8'd20;
            rx_shift <= 8'b0;
        end 
        else begin
            if (!cs_)
            begin
            if (shift_edge) begin
                if (!(CPHA && bit_count == 0)) begin
                    tx_shift <= {tx_shift[6:0], 1'b0};
                end
            end
            if (sample_edge) begin
                bit_count <= bit_count + 1;
                rx_shift <= {rx_shift[6:0], mosi};
            end
            if (shift_edge && bit_count == 8) begin
                bit_count <= 4'b0;
                tx_count <= tx_count + 8'd1;
                tx_shift <= tx_count + 8'd1;
                rx_shift <= 8'b0;
            end
        end 
        else if (cs_rising_edge && bit_count == 8) begin
            bit_count <= 0;
            tx_count <= tx_count + 8'd1;
            tx_shift <= tx_count + 8'd1;
            rx_shift <= 8'b0;
        end
        else begin
            bit_count <= 0;
            tx_shift <= tx_count;
            rx_shift <= 8'b0;
        end
    end
    end

endmodule