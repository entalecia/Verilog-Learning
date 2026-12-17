`timescale 1ns/1ps

module tb_top_rv32;
    reg clk;
    reg rst;

    top_rv32 dut (
        .clk (clk),
        .rst (rst)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (!rst) begin
            $display("Cyc %2d | PC=0x%02h | Instr=0x%08h | ALU=0x%08h | RegWr=%b | WB=0x%08h",
                     cycle,
                     dut.pc,
                     dut.read_instruction,
                     dut.alu_result,
                     dut.regWrite,
                     dut.write_data);
        end
    end

    initial begin
        $dumpfile("rv32.vcd");
        $dumpvars(0, tb_top_rv32);

        rst = 1'b1;
        #12;
        rst = 1'b0;

        #150;

        $display("Simulation finished.");
        $finish;
    end
endmodule