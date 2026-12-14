`timescale 1ns / 1ps

module tb_i2c;
    logic clk;
    logic rst_;
    logic scl;
    logic ack;
    logic sda_en;
    logic [7:0] read_data;
    wire sda;

    localparam logic [6:0] ADDRESS = 7'b0101010;
    localparam logic [7:0] DATA = 8'b00001111;

    i2c_slave uut (
        .clk(clk),
        .rst_(rst_),
        .scl(scl),
        .sda(sda)
    );
    
    assign sda = (sda_en) ? 1'b0 : 1'bz; // 1 means SDA low, 0 means release
    pullup(sda);

    initial clk = 0;
    always #5 clk = ~clk; // 100MHz clock

    initial begin
        $dumpfile("tb_i2c.vcd");
        $dumpvars(0, tb_i2c);

        rst_ = 0;
        sda_en = 0;
        scl = 1'b1;

        $display("Starting I2C testbench");
        $display("Applying reset");
        // IDLE CONDITION
        scl = 1;
        sda_en = 0;
        #10;
        rst_ = 1;

        $display("Releasing reset");
        $display("Generating start condition");
        // START CONDITION
        scl = 1;
        sda_en = 0;
        #10;
        sda_en = 1;
        #10;
        scl = 0; // You cannot change SDA when SCL is high
        #10;

        $display("Sending address");
        // SEND ADDRESS
        for (int i = 6; i >= 0; i = i - 1) begin
            sda_en = ~ADDRESS[i]; // en = 0 means release, 1 means low
            #10;
            scl = 1;
            #10;
            scl = 0;
            #10;
        end

        $display("Sending Write bit");
        sda_en = 1; // Write operation (R/W = 0)
        #10;
        scl = 1;
        #10;
        scl = 0;
        #10;

        sda_en = 0; // Releasing SDA for ACK bit from the slave
        #10;
        scl = 1;
        $display("Reading ACK bit");
        ack = ~sda;
        #10;
        scl = 0; // Setting scl 0 for read / write sequence
        #10;

        if (ack)
            $display("ACK received");
        else
            $display("NACK received");

        $display("Writing data");
        for (int i = 7; i >= 0; i = i - 1) begin
            sda_en = ~DATA[i];
            #10;
            scl = 1;
            #10;
            scl = 0;
            #10;
        end

        sda_en = 0; // Releasing SDA for ACK bit from the slave
        #10;
        scl = 1;
        $display("Reading ACK bit for data");
        ack = ~sda;
        #10;
        scl = 0;
        #10;
        if (ack)
            $display("ACK received for data");
        else
            $display("NACK received for data");


        $display("Generating stop condition");
        // STOP CONDITION
        sda_en = 1;
        #10;
        scl = 1;
        #10;
        sda_en = 0; // Stop condition: SDA rising edge while SCL is high
        #10;

        $display("Generating start condition again");
        // START CONDITION
        scl = 1;
        sda_en = 0;
        #10;
        sda_en = 1;
        #10;
        scl = 0; // You cannot change SDA when SCL is high
        #10;

        $display("Sending address");
        // SEND ADDRESS
        for (int i = 6; i >= 0; i = i - 1) begin
            sda_en = ~ADDRESS[i]; // en = 0 means release, 1 means low
            #10;
            scl = 1;
            #10;
            scl = 0;
            #10;
        end

        $display("Sending Read bit");
        sda_en = 0; // Read operation (R/W = 1)
        #10;
        scl = 1;
        #10;
        scl = 0;
        #10;

        sda_en = 0; // Releasing SDA for ACK bit from the slave
        #10;
        scl = 1;
        $display("Reading ACK bit");
        ack = ~sda;
        #10;
        scl = 0; // Setting scl 0 for read / write sequence
        #10;

        if (ack)
            $display("ACK received");
        else
            $display("NACK received");

        $display("Reading data");
        for (int i = 7; i >= 0; i = i - 1) begin
            #10;
            scl = 1;
            #10;
            read_data[i] = sda;
            scl = 0;
            #10;
        end
        $display("Data read: %b", read_data);

        if (read_data == 8'b11110000) begin
            $display("Sending read ACK");
            sda_en = 0; // ACK
        end else begin
            $display("Sending read NACK");
            sda_en = 1; // NACK
        end
        #10;
        scl = 1;
        #10;
        scl = 0;
        #10;
        sda_en = 0; // Release SDA after sending ACK/NACK
        #10;

        $display("Generating stop condition");
        // STOP CONDITION
        sda_en = 1;
        #10;
        scl = 1;
        #10;
        sda_en = 0; // Stop condition: SDA rising edge while SCL is high
        #10;

        $finish;
    end


endmodule
