`timescale 1ns/1ps

module tb_top_rv32;
    reg         clk;
    reg         rst;
    wire [31:0] dbg_pc;
    wire [31:0] dbg_instr;
    wire [31:0] dbg_alu_result;
    wire [31:0] dbg_write_data;
    wire        dbg_reg_write;

    top_rv32 dut (
        .clk            (clk),
        .rst            (rst),
        .dbg_pc         (dbg_pc),
        .dbg_instr      (dbg_instr),
        .dbg_alu_result (dbg_alu_result),
        .dbg_write_data (dbg_write_data),
        .dbg_reg_write  (dbg_reg_write)
    );

    // 50 MHz clock (20 ns period)
    initial clk = 1'b0;
    always #10 clk = ~clk;

    integer cycle;
    initial cycle = 0;

    always @(posedge clk) begin
        if (!rst) begin
            cycle = cycle + 1;
            $display("Cyc %2d | PC=0x%02h | Instr=0x%08h | ALU=0x%08h | RegWr=%b | WB=0x%08h",
                     cycle, dbg_pc, dbg_instr, dbg_alu_result, dbg_reg_write, dbg_write_data);
        end
    end

    initial begin
        rst = 1'b1;
        #200;
        rst = 1'b0;

        #300;
        $display("Simulation finished.");
        $finish;
    end
endmodule