module alu (
    input [31:0] op1,
    input [31:0] op2,
    input [3:0] alu_control,
    output reg [31:0] alu_result
);

    always @(*) begin
        case (alu_control)
            4'b0000: alu_result = op1 + op2; // ADD
            4'b0001: alu_result = op1 - op2; // SUB
            4'b0010: alu_result = op1 << op2[4:0]; // SLL
            4'b0011: alu_result = ($signed(op1) < $signed(op2)) ? 32'd1 : 32'd0; // SLT / BLT
            4'b0100: alu_result = (op1 < op2) ? 32'd1 : 32'd0; // SLTU / BLTU
            4'b0101: alu_result = op1 ^ op2; // XOR
            4'b0110: alu_result = op1 >> op2[4:0]; // SRL
            4'b0111: alu_result = $signed(op1) >>> op2[4:0]; // SRA
            4'b1000: alu_result = op1 | op2; // OR
            4'b1001: alu_result = op1 & op2; // AND
            4'b1010: alu_result = (op1 == op2) ? 32'd1 : 32'd0; // BEQ
            4'b1011: alu_result = (op1 != op2) ? 32'd1 : 32'd0; // BNE
            4'b1100: alu_result = ($signed(op1) >= $signed(op2)) ? 32'd1 : 32'd0; // BGE
            4'b1101: alu_result = (op1 >= op2) ? 32'd1 : 32'd0; // BGEU
            4'b1110: alu_result = op1 + 32'd4; // PC + 4
        endcase
    end
endmodule