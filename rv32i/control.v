module Control_Unit(
    input [6:0] opcode,
    output reg lui, PcSrc, MemRead, MemWrite, MemToReg, Jump, Branch, AluSrc1, AluSrc2, RegWrite,
    output reg [2:0] AluOp
);
    always @(*) begin
        lui = 0; PcSrc = 0; MemRead = 0; MemWrite = 0; AluOp = 0; MemToReg = 0; Jump = 0; Branch = 0; AluSrc1 = 0; AluSrc2 = 0; RegWrite = 0;
        case (opcode)
            7'b0110011: begin // R Type
                RegWrite = 1;
                AluOp = 3'b010;
            end

            7'b0010011: begin // I Type
                RegWrite = 1;
                AluSrc1 = 1;
                AluOp = 3'b011;
            end

            7'b0000011: begin // Load
                RegWrite = 1;
                AluSrc1 = 1;
                MemRead = 1;
                MemToReg = 1;
                AluOp = 3'b000;
            end

            7'b0100011: begin // Store
                MemWrite = 1;
                AluSrc1 = 1;
                AluOp = 3'b000;
            end

            7'b1100011: begin // Branch
                Branch = 1;
                AluOp = 3'b001;
            end

            7'b1101111: begin // JAL
                RegWrite = 1;
                AluSrc2 = 1;
                Jump = 1;
                AluOp = 3'b100;
            end

            7'b1100111: begin // JALR
                RegWrite = 1;
                AluSrc2 = 1;
                Jump = 1;
                PcSrc = 1;
                AluOp = 3'b100;
            end

            7'b0110111: begin // LUI
                RegWrite = 1;
                lui = 1;
                AluOp = 3'b000;
            end

            7'b0010111: begin // AUIPC
                RegWrite = 1;
                AluSrc2 = 1;
                AluSrc1 = 1;
                AluOp = 3'b000;
            end
        endcase
    end

endmodule