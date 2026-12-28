`timescale 1ns/1ps

module tb_alu;
    logic [31:0] op1;
    logic [31:0] op2;
    logic [3:0] alu_control;
    logic [31:0] alu_result;
    alu uut (
        .op1(op1),
        .op2(op2),
        .alu_control(alu_control),
        .alu_result(alu_result)
    );

    initial begin
        $dumpfile("tb_alu.vcd");
        $dumpvars(0, tb_alu);
        
        // Test ADD
        op1 = 32'd10;
        op2 = 32'd5;
        alu_control = 4'b0000;
        #10;

        // Test SUB
        op1 = 32'd10;
        op2 = 32'd5;
        alu_control = 4'b0001;
        #10;

        $finish;
    end
endmodule