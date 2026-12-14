module i2c_slave(
    input logic clk,
    input logic rst_,
    inout wire sda,
    input logic scl
);

    logic sda_en;
    logic [6:0] address = 7'b0101010;

    assign sda = (sda_en) ? 1'b0 : 1'bz; // 1 means SDA low, 0 means release

    logic prev_sda, prev_scl, sda_falling, sda_rising, scl_falling, scl_rising;
    logic start_condition, stop_condition;
    logic [3:0] bit_count = 4'b0;
    logic [7:0] shift_reg = 8'b0;
    logic [7:0] data = 8'b11110000;

    always_ff @(posedge clk or negedge rst_)
    begin
        if (!rst_)
        begin
            prev_sda <= 1'b1;
            prev_scl <= 1'b1;
            sda_en <= 1'b0;
        end

        else 
        begin
            prev_sda <= sda;
            prev_scl <= scl;
        end
    end
    
    assign sda_falling = (prev_sda & ~sda);
    assign sda_rising = (~prev_sda & sda);
    assign scl_falling = (prev_scl & ~scl);
    assign scl_rising = (~prev_scl & scl);

    assign start_condition = (sda_falling & scl); // Start condition: SDA falling edge and SCL high
    assign stop_condition = (sda_rising & scl); // Stop condition: SDA rising edge and SCL high

    typedef enum logic [3:0] {
        IDLE,
        ADDR,
        ADDR_ACK,
        WRITE,
        WRITE_ACK,
        READ,
        READ_ACK
    } i2c_states;

    i2c_states state;

    always_ff @(posedge clk or negedge rst_)
    begin
        if (!rst_)
        begin
            state <= IDLE;
            bit_count <= 4'b0;
        end

        else
        begin
            if (start_condition)
                state <= ADDR;
            else if (stop_condition)
                state <= IDLE;
        end

        case (state)
        IDLE: begin
            bit_count <= 4'b0;
        end

        ADDR: begin
            if (scl_rising)begin
                bit_count <= bit_count + 1'b1;
                shift_reg <= {shift_reg[6:0], sda};
            end
            if (bit_count == 4'b1000 & scl_falling)begin
                if (shift_reg[7:1] == address) begin
                    sda_en <= 1'b1; // Pull SDA low for ACK
                    state <= ADDR_ACK;
                end
                else
                    state <= IDLE;
            end
        end

        ADDR_ACK: begin
            sda_en <= 1'b1; // Pull SDA low for ACK
            if (scl_falling) begin
                bit_count <= 4'b0;
                sda_en <= 1'b0; // Release SDA for R/W
                if (shift_reg[0] == 1'b0)
                    state <= WRITE;
                else begin
                    sda_en <= ~data[7]; // Prepare for writing on the next falling edge
                    state <= READ;
                end
            end
        end

        WRITE: begin
            if (scl_rising) begin
                bit_count <= bit_count + 1'b1;
                shift_reg <= {shift_reg[6:0], sda};
            end
            if (bit_count == 4'b1000 & scl_falling) begin
                sda_en <= 1'b1; // Pull SDA low for ACK
                state <= WRITE_ACK;
            end
        end

        WRITE_ACK: begin
            sda_en <= 1'b1; // Pull SDA low for ACK
            if (scl_falling) begin
                bit_count <= 4'b0;
                sda_en <= 1'b0; // Release SDA for next byte
                state <= WRITE;
            end
        end

        READ: begin
            if (scl_falling) begin
                sda_en <= ~data[6 - bit_count];
                bit_count <= bit_count + 1'b1;
            end
            if (bit_count == 4'b0111 & scl_falling) begin
                sda_en <= 1'b0; // Release SDA for ACK from master
                state <= READ_ACK;
            end
        end

        READ_ACK: begin
            sda_en <= 1'b0;
            if (scl_rising) begin
                bit_count <= 4'b0;
                if (sda == 1'b0)
                    state <= READ;
                else
                    state <= IDLE;
            end
        end

        default: begin
            state <= IDLE;
        end
        endcase
    end
endmodule

