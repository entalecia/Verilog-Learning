`timescale 1ns / 1ps

import axi_vip_pkg::*;
import design_1_axi_vip_0_0_pkg::*;

module tb_axi_i2c_vip;

    // 1. Match this to the base address shown in your Address Editor!
    localparam xil_axi_ulong BASE_ADDR  = 32'h44A0_0000;
    localparam [6:0]         SLAVE_ADDR = 7'b0101010;   // 0x2A
    localparam integer       I2C_HALF   = 500;          // 500 ns half-period (~1 MHz SCL, fast sim)

    // Clock & active-low reset (100 MHz -> 10 ns period)
    bit aclk    = 1'b0;
    bit aresetn = 1'b0;
    always #5 aclk = ~aclk;

    // Open-drain I2C bus signals
    reg  scl_drv = 1'b1;
    reg  sda_drv = 1'b1;  // 1 = release (high-Z), 0 = pull low
    wire scl     = scl_drv;
    wire sda;
    pullup(sda);
    assign sda = (sda_drv == 1'b0) ? 1'b0 : 1'bz;

    // 2. Instantiate your Block Design wrapper
    //    (Check design_1_wrapper.v if Vivado named the external ports differently)
    design_1_wrapper dut (
        .aclk_0    (aclk),
        .s00_axi_aresetn_0 (aresetn),
        .scl_0     (scl),
        .sda_0     (sda)
    );

    // AXI VIP Master Agent
    design_1_axi_vip_0_0_mst_t master_agent;

    bit [31:0]     rd_data;
    xil_axi_resp_t resp;
    bit            i2c_ack;
    bit [7:0]      i2c_rx;
    integer        errors = 0;

    // =========================================================================
    // Helper Tasks: Bit-Banged I2C Master
    // =========================================================================
    task automatic i2c_start();
        begin
            sda_drv = 1'b1;
            scl_drv = 1'b1;
            #(I2C_HALF);
            sda_drv = 1'b0;
            #(I2C_HALF);
            scl_drv = 1'b0;
        end
    endtask

    task automatic i2c_stop();
        begin
            sda_drv = 1'b0;
            #(I2C_HALF);
            scl_drv = 1'b1;
            #(I2C_HALF);
            sda_drv = 1'b1;
            #(I2C_HALF);
        end
    endtask

    task automatic i2c_write_byte(input bit [7:0] data, output bit ack);
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drv = data[i];
                #(I2C_HALF);
                scl_drv = 1'b1;
                #(I2C_HALF);
                scl_drv = 1'b0;
            end
            // Release SDA for slave ACK (0 = ACK, 1 = NACK)
            sda_drv = 1'b1;
            #(I2C_HALF);
            scl_drv = 1'b1;
            #(I2C_HALF / 2);
            ack = sda;
            #(I2C_HALF / 2);
            scl_drv = 1'b0;
        end
    endtask

    task automatic i2c_read_byte(input bit send_nack, output bit [7:0] data);
        integer i;
        begin
            sda_drv = 1'b1;
            for (i = 7; i >= 0; i = i - 1) begin
                #(I2C_HALF);
                scl_drv = 1'b1;
                #(I2C_HALF / 2);
                data[i] = sda;
                #(I2C_HALF / 2);
                scl_drv = 1'b0;
            end
            // Master drives ACK (0) or NACK (1)
            sda_drv = send_nack;
            #(I2C_HALF);
            scl_drv = 1'b1;
            #(I2C_HALF);
            scl_drv = 1'b0;
            sda_drv = 1'b1;
        end
    endtask

    // =========================================================================
    // Main AXI VIP + I2C Verification Sequence
    // =========================================================================
    initial begin
        // Start AXI VIP Master Agent
        master_agent = new("master vip agent", dut.design_1_i.axi_vip_0.inst.IF);
        master_agent.set_agent_tag("Master VIP");
        master_agent.set_verbosity(0); // Change to 400 to print every AXI handshake detail
        master_agent.start_master();

        // Hold reset low for 20 clocks (AXI VIP requires >= 16 clocks)
        aresetn = 1'b0;
        #200;
        aresetn = 1'b1;
        #100;

        // ---------------------------------------------------------------------
        // TEST 1: AXI Register Write/Readback + I2C Read (Verifies tx_data)
        // ---------------------------------------------------------------------
        $display("--- TEST 1: AXI Write TX_DATA (0xA5) -> External I2C Master Reads ---");
        master_agent.AXI4LITE_WRITE_BURST(BASE_ADDR + 32'h00, 3'b000, 32'h0000_00A5, resp);
        master_agent.AXI4LITE_READ_BURST (BASE_ADDR + 32'h00, 3'b000, rd_data, resp);
        $display("  AXI TX_DATA readback = 0x%08h (exp 0x000000a5), resp=%0d", rd_data, resp);
        if (rd_data[7:0] !== 8'hA5 || resp !== XIL_AXI_RESP_OKAY) errors++;

        // External I2C Master reads 1 byte from slave address 0x2A
        i2c_start();
        i2c_write_byte({SLAVE_ADDR, 1'b1}, i2c_ack);
        $display("  I2C Read Addr ACK = %0b (exp 0)", i2c_ack);
        if (i2c_ack !== 1'b0) errors++;

        i2c_read_byte(1'b1, i2c_rx); // Send NACK after single byte
        i2c_stop();
        $display("  I2C Master received = 0x%02h (exp 0xa5)", i2c_rx);
        if (i2c_rx !== 8'hA5) errors++;

        #200;

        // ---------------------------------------------------------------------
        // TEST 2: External I2C Master Writes 0x3C -> AXI Reads STATUS & RX_DATA
        // ---------------------------------------------------------------------
        $display("--- TEST 2: External I2C Master Writes 0x3C -> AXI Reads RX_DATA ---");
        i2c_start();
        i2c_write_byte({SLAVE_ADDR, 1'b0}, i2c_ack);
        if (i2c_ack !== 1'b0) begin
            $display("  FAIL: Slave did not ACK write address");
            errors++;
        end
        i2c_write_byte(8'h3C, i2c_ack);
        if (i2c_ack !== 1'b0) begin
            $display("  FAIL: Slave did not ACK write data");
            errors++;
        end
        i2c_stop();

        #200;

        // CPU polls STATUS (0x08) -> rx_flag must be 1
        master_agent.AXI4LITE_READ_BURST(BASE_ADDR + 32'h08, 3'b000, rd_data, resp);
        $display("  AXI STATUS (0x08)  = 0x%08h (exp 0x00000001)", rd_data);
        if (rd_data[0] !== 1'b1) errors++;

        // CPU reads RX_DATA (0x0C) -> must be 0x3C
        master_agent.AXI4LITE_READ_BURST(BASE_ADDR + 32'h0C, 3'b000, rd_data, resp);
        $display("  AXI RX_DATA (0x0C) = 0x%08h (exp 0x0000003c)", rd_data);
        if (rd_data[7:0] !== 8'h3C) errors++;

        // CPU clears rx_flag via CLR_FLAG (0x04): write 1, then write 0
        master_agent.AXI4LITE_WRITE_BURST(BASE_ADDR + 32'h04, 3'b000, 32'h0000_0001, resp);
        master_agent.AXI4LITE_WRITE_BURST(BASE_ADDR + 32'h04, 3'b000, 32'h0000_0000, resp);

        // Confirm STATUS dropped back to 0
        master_agent.AXI4LITE_READ_BURST(BASE_ADDR + 32'h08, 3'b000, rd_data, resp);
        $display("  AXI STATUS after clear = 0x%08h (exp 0x00000000)", rd_data);
        if (rd_data[0] !== 1'b0) errors++;

        if (errors == 0)
            $display("=== AXI VIP + I2C SLAVE VERIFICATION PASSED (0 ERRORS) ===");
        else
            $display("=== VERIFICATION FAILED WITH %0d ERROR(S) ===", errors);

        $finish;
    end

endmodule