`timescale 1ns/1ps

module tb_i2c_slave;

    // 1. Testbench signals
    reg        clk;
    reg        rst_;
    reg        scl;
    reg        m_sda_oe;    // Master open-drain enable (1 = pull low, 0 = float)
    wire       sda;
    wire [7:0] rx_data;
    wire       rx_valid;

    // Open-drain bus model with external pull-up resistor
    pullup(sda);
    assign sda = m_sda_oe ? 1'b0 : 1'bz;

    // 2. Instantiate the top-level wrapper (matches Vivado Synth/Impl)
    i2c_slave_top dut (
        .clk      (clk),
        .rst_     (rst_),
        .scl      (scl),
        .sda      (sda),
        .rx_data  (rx_data),
        .rx_valid (rx_valid)
    );

    // 3. 50 MHz system clock (20 ns period: rises at 10, 30, 50... falls at 20, 40, 60...)
    initial clk = 1'b0;
    always #10 clk = ~clk;

    // 100 kHz I2C half-period (5,000 ns)
    localparam HALF_SCL = 5000;

    // Monitor rx_valid: counts how many 1-cycle strobes occurred
    integer rx_count;
    always @(posedge clk or negedge rst_) begin
        if (!rst_)
            rx_count <= 0;
        else if (rx_valid)
            rx_count <= rx_count + 1;
    end

    // 4. Reusable I2C Master Tasks
    task i2c_start;
        begin
            m_sda_oe = 1'b0;             #HALF_SCL;
            scl = 1'b1;                  #HALF_SCL; 
            m_sda_oe = 1'b1;             #HALF_SCL; // SDA falls while SCL is high
            scl = 1'b0;                  #HALF_SCL;
        end
    endtask

    task i2c_stop;
        begin
            m_sda_oe = 1'b1; scl = 1'b0; #HALF_SCL;
            scl = 1'b1;                  #HALF_SCL;
            m_sda_oe = 1'b0;             #HALF_SCL; // SDA rises while SCL is high
        end
    endtask

    task i2c_write_byte(input [7:0] data, output ack);
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                m_sda_oe = ~data[i]; // Drive 0 by pulling low; drive 1 by releasing
                #HALF_SCL; scl = 1'b1;
                #HALF_SCL; scl = 1'b0;
            end
            // 9th clock: release SDA and sample slave ACK (0 = ACK, 1 = NACK)
            m_sda_oe = 1'b0;
            #HALF_SCL; scl = 1'b1;
            ack = ~sda;
            #HALF_SCL; scl = 1'b0;
        end
    endtask

    task i2c_read_byte(input send_ack, output [7:0] data);
        integer i;
        begin
            m_sda_oe = 1'b0; // Release SDA so slave can drive data
            for (i = 7; i >= 0; i = i - 1) begin
                #HALF_SCL; scl = 1'b1;
                data[i] = sda;
                #HALF_SCL; scl = 1'b0;
            end
            // 9th clock: master sends ACK (1 -> pull low) or NACK (0 -> release)
            m_sda_oe = send_ack;
            #HALF_SCL; scl = 1'b1;
            #HALF_SCL; scl = 1'b0;
            m_sda_oe = 1'b0;
        end
    endtask

    // 5. Self-Checking Test Sequence
    reg       ack;
    reg [7:0] rd_val;
    integer   errors;

    initial begin
        $dumpfile("i2c_wave.vcd");
        $dumpvars(0, tb_i2c_slave);

        errors   = 0;
        rst_     = 1'b0;
        scl      = 1'b1;
        m_sda_oe = 1'b0;

        // Hold reset for 200 ns (clears Vivado's 100 ns GSR in timing sim)
        #200;
        rst_ = 1'b1;
        #1000; // Wait on idle bus before starting (aligns edges away from posedge clk)

        // --- TEST 1: Wrong Address (0x55) -> Expect NACK ---
        i2c_start();
        i2c_write_byte({7'b1010101, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $display("FAIL Test 1: Wrong address was ACKed!");
            errors = errors + 1;
        end else begin
            $display("PASS Test 1: Wrong address ignored.");
        end
        i2c_stop();
        #10000;

        // --- TEST 2: Multi-Byte Write (0xA5, then duplicate 0xA5) ---
        i2c_start();
        i2c_write_byte({7'b0101010, 1'b0}, ack);
        if (ack !== 1'b1) begin $display("FAIL Test 2a: Addr NACKed"); errors = errors + 1; end

        i2c_write_byte(8'b10100101, ack);
        if (ack !== 1'b1 || rx_data !== 8'hA5 || rx_count !== 1) begin
            $display("FAIL Test 2b: Byte 1 mismatch (rx=0x%h, cnt=%0d)", rx_data, rx_count);
            errors = errors + 1;
        end

        i2c_write_byte(8'b10100101, ack); // Duplicate byte tests rx_valid pulse!
        if (ack !== 1'b1 || rx_data !== 8'b10100101 || rx_count !== 2) begin
            $display("FAIL Test 2c: Duplicate byte missed (rx=0x%h, cnt=%0d)", rx_data, rx_count);
            errors = errors + 1;
        end else begin
            $display("PASS Test 2: Multi-byte & duplicate write passed (rx_count=%0d).", rx_count);
        end
        i2c_stop();
        #10000;

        // --- TEST 3: Write 0xF1 -> Repeated START -> 2-Byte Read + Master NACK ---
        i2c_start();
        i2c_write_byte({7'b0101010, 1'b0}, ack);
        i2c_write_byte(8'b11110001, ack);          // MSB = 1 catches bit-7 shift bugs
        i2c_start();                         // Repeated START (no STOP!)
        i2c_write_byte({7'b0101010, 1'b1}, ack);  // Read mode
        i2c_read_byte(1'b1, rd_val);         // Byte 1 + Master ACK
        if (rd_val !== 8'b11110001) begin
            $display("FAIL Test 3a: Read byte 1 got 0x%h (expected 0xF1)", rd_val);
            errors = errors + 1;
        end
        i2c_read_byte(1'b0, rd_val);         // Byte 2 + Master NACK
        if (rd_val !== 8'b11110001) begin
            $display("FAIL Test 3b: Read byte 2 got 0x%h (expected 0xF1)", rd_val);
            errors = errors + 1;
        end else begin
            $display("PASS Test 3: Repeated START + 2-byte read passed (0x%h).", rd_val);
        end
        i2c_stop();
        #10000;

        // --- TEST 4: Mid-Byte STOP Abort -> Verify SDA is Released ---
        i2c_start();
        i2c_write_byte({7'b0101010, 1'b0}, ack);
        m_sda_oe = 1'b1; #HALF_SCL; scl = 1'b1; #HALF_SCL; scl = 1'b0; // Send 1 bit
        i2c_stop(); // Abort mid-byte!
        #2000;
        if (sda !== 1'b1 || rx_count !== 3) begin
            $display("FAIL Test 4: Bus locked or false rx_valid after abort (sda=%b, cnt=%0d)", sda, rx_count);
            errors = errors + 1;
        end else begin
            $display("PASS Test 4: Bus cleanly released after mid-byte STOP.");
        end

        if (errors == 0)
            $display("=== ALL I2C TESTS PASSED ===");
        else
            $display("=== FAILED WITH %0d ERROR(S) ===", errors);

        $finish;
    end

endmodule