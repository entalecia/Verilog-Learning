module ALU_Control(
    input  [2:0] AluOp,
    input  [2:0] funct3,      // instr[14:12]
    input        funct7_5,    // instr[30]
    output reg [3:0] AluControl
);
    always @(*) begin
        AluControl = 4'b0000;

        case (AluOp)
            3'b000: AluControl = 4'b0000; // Load, Store, AUIPC -> always ADD
            3'b100: AluControl = 4'b1110; // JAL, JALR -> always op1 + 4

            3'b001: begin // Branch
                case (funct3)
                    3'b000: AluControl = 4'b1010; // BEQ
                    3'b001: AluControl = 4'b1011; // BNE
                    3'b100: AluControl = 4'b0011; // BLT  (reuses SLT)
                    3'b101: AluControl = 4'b1100; // BGE
                    3'b110: AluControl = 4'b0100; // BLTU (reuses SLTU)
                    3'b111: AluControl = 4'b1101; // BGEU
                    default: AluControl = 4'b0000;
                endcase
            end

            3'b010: begin // R-Type
                case (funct3)
                    3'b000: AluControl = (funct7_5) ? 4'b0001 : 4'b0000; // SUB : ADD
                    3'b001: AluControl = 4'b0010; // SLL
                    3'b010: AluControl = 4'b0011; // SLT
                    3'b011: AluControl = 4'b0100; // SLTU
                    3'b100: AluControl = 4'b0101; // XOR
                    3'b101: AluControl = (funct7_5) ? 4'b0111 : 4'b0110; // SRA : SRL
                    3'b110: AluControl = 4'b1000; // OR
                    3'b111: AluControl = 4'b1001; // AND
                endcase
            end

            3'b011: begin // I-Type ALU (only check funct7_5 for shifts!)
                case (funct3)
                    3'b000: AluControl = 4'b0000; // ADDI
                    3'b001: AluControl = 4'b0010; // SLLI
                    3'b010: AluControl = 4'b0011; // SLTI
                    3'b011: AluControl = 4'b0100; // SLTIU
                    3'b100: AluControl = 4'b0101; // XORI
                    3'b101: AluControl = (funct7_5) ? 4'b0111 : 4'b0110; // SRAI : SRLI
                    3'b110: AluControl = 4'b1000; // ORI
                    3'b111: AluControl = 4'b1001; // ANDI
                endcase
            end
        endcase
    end
endmodule