// Core synthesizable I2C Slave (Verilog-2001)
module i2c_slave #(
    parameter [6:0] SLAVE_ADDR = 7'b0101010
)(
    input  wire       clk,
    input  wire       rst_,
    input  wire       scl,
    input  wire       sda_in,
    output reg        sda_oe,     // 1 = pull SDA low, 0 = release SDA (high-Z)
    input  wire [7:0] tx_data,    // Byte to send when master reads
    output reg  [7:0] rx_data,    // Last byte received when master writes
    output reg        rx_valid    
);

    // 1. 3-FF Synchronizers for asynchronous bus lines
    reg [2:0] scl_sync;
    reg [2:0] sda_sync;

    always @(posedge clk or negedge rst_) begin
        if (!rst_) begin
            scl_sync <= 3'b111;
            sda_sync <= 3'b111;
        end else begin
            scl_sync <= {scl_sync[1:0], scl};
            sda_sync <= {sda_sync[1:0], sda_in};
        end
    end

    wire scl_rising  = (scl_sync[2:1] == 2'b01);
    wire scl_falling = (scl_sync[2:1] == 2'b10);
    wire sda_falling = (sda_sync[2:1] == 2'b10);
    wire sda_rising  = (sda_sync[2:1] == 2'b01);
    wire sda_level   = sda_sync[1];

    wire start_cond  = sda_falling && scl_sync[1] && scl_sync[2];
    wire stop_cond   = sda_rising  && scl_sync[1] && scl_sync[2];

    localparam [2:0]
        IDLE      = 3'd0,
        ADDR      = 3'd1,
        ADDR_ACK  = 3'd2,
        WRITE     = 3'd3,
        WRITE_ACK = 3'd4,
        READ      = 3'd5,
        READ_ACK  = 3'd6;

    reg [2:0] state;
    reg [3:0] bit_count;
    reg [7:0] shift_reg;
    reg       rw_bit;
    reg       master_ack;

    // 4. Single Sequential FSM
    always @(posedge clk or negedge rst_) begin
        if (!rst_) begin
            state      <= IDLE;
            bit_count  <= 4'd0;
            shift_reg  <= 8'd0;
            sda_oe     <= 1'b0;
            rw_bit     <= 1'b0;
            master_ack <= 1'b0;
            rx_data    <= 8'd0;
            rx_valid   <= 1'b0;
        end else begin
            rx_valid <= 1'b0;

            // Highest priority: START / Repeated START / STOP
            if (start_cond) begin
                state     <= ADDR;
                bit_count <= 4'd0;
                sda_oe    <= 1'b0;
            end else if (stop_cond) begin
                state     <= IDLE;
                bit_count <= 4'd0;
                sda_oe    <= 1'b0;
            end else begin
                case (state)
                    IDLE: begin
                        sda_oe    <= 1'b0;
                        bit_count <= 4'd0;
                    end

                    ADDR: begin
                        if (scl_rising) begin
                            shift_reg <= {shift_reg[6:0], sda_level};
                            bit_count <= bit_count + 4'd1;
                        end else if (scl_falling && (bit_count == 4'd8)) begin
                            bit_count <= 4'd0;
                            if (shift_reg[7:1] == SLAVE_ADDR) begin
                                sda_oe <= 1'b1; // Drive ACK low for 9th clock
                                rw_bit <= shift_reg[0];
                                state  <= ADDR_ACK;
                            end else begin
                                sda_oe <= 1'b0; // Not our address
                                state  <= IDLE;
                            end
                        end
                    end

                    ADDR_ACK: begin
                        sda_oe <= 1'b1; // Hold ACK through 9th clock
                        if (scl_falling) begin
                            bit_count <= 4'd0;
                            if (rw_bit == 1'b0) begin
                                sda_oe <= 1'b0; // Release SDA for master write
                                state  <= WRITE;
                            end else begin
                                shift_reg <= tx_data;
                                sda_oe    <= ~tx_data[7]; // Drive MSB immediately
                                state     <= READ;
                            end
                        end
                    end

                    WRITE: begin
                        if (scl_rising) begin
                            shift_reg <= {shift_reg[6:0], sda_level};
                            bit_count <= bit_count + 4'd1;
                        end else if (scl_falling && (bit_count == 4'd8)) begin
                            rx_data   <= shift_reg;
                            rx_valid  <= 1'b1;
                            sda_oe    <= 1'b1; // Drive ACK low for 9th clock
                            bit_count <= 4'd0;
                            state     <= WRITE_ACK;
                        end
                    end

                    WRITE_ACK: begin
                        sda_oe <= 1'b1;
                        if (scl_falling) begin
                            sda_oe    <= 1'b0; // Release SDA for next byte
                            bit_count <= 4'd0;
                            state     <= WRITE;
                        end
                    end

                    READ: begin
                        if (scl_falling) begin
                            if (bit_count < 4'd7) begin
                                sda_oe    <= ~shift_reg[6];
                                shift_reg <= {shift_reg[6:0], 1'b0};
                                bit_count <= bit_count + 4'd1;
                            end else begin
                                sda_oe     <= 1'b0; // Release SDA for master ACK/NACK
                                bit_count  <= 4'd0;
                                master_ack <= 1'b0;
                                state      <= READ_ACK;
                            end
                        end
                    end

                    READ_ACK: begin
                        sda_oe <= 1'b0;
                        if (scl_rising) begin
                            master_ack <= ~sda_level; // 0 on SDA = ACK
                        end else if (scl_falling) begin
                            bit_count <= 4'd0;
                            if (master_ack) begin
                                shift_reg <= tx_data;
                                sda_oe    <= ~tx_data[7]; // Preload MSB of next byte
                                state     <= READ;
                            end else begin
                                state     <= IDLE; // Master NACKed
                            end
                        end
                    end

                    default: begin
                        state  <= IDLE;
                        sda_oe <= 1'b0;
                    end
                endcase
            end
        end
    end
endmodule

// Top-level pin wrapper for FPGA / Bench Open-Drain I/O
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