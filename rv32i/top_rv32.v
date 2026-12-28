module top_rv32(
    input  wire        clk,
    input  wire        rst,
    output wire [31:0] dbg_pc,
    output wire [31:0] dbg_instr,
    output wire [31:0] dbg_alu_result,
    output wire [31:0] dbg_write_data,
    output wire        dbg_reg_write
);

    wire [31:0] next_pc;
    wire [31:0] pc;
    wire [31:0] read_instruction;
    wire [31:0] write_data;
    wire regWrite;
    wire [31:0] read_data1;
    wire [31:0] read_data2;
    wire [31:0] imm;
    wire [31:0] op1;
    wire [31:0] op2;
    wire [31:0] pc_sum;
    wire [3:0] alu_control;
    wire [31:0] alu_result;
    wire [31:0] read_data_mem;
    wire lui;
    wire PcSrc;
    wire MemRead;
    wire MemWrite;
    wire MemToReg;
    wire Jump;
    wire Branch;
    wire AluSrc1;
    wire AluSrc2;
    wire [2:0] AluOp;
    wire [31:0] mux1;
    wire [31:0] mux2;
    wire [31:0] mux3;

    pc pc_inst(
        .clk(clk),
        .rst(rst),
        .next_pc(next_pc),
        .pc(pc)
    );

    imem imem_inst(
        .read_address(pc),
        .read_instruction(read_instruction)
    );

    reg_file reg_file_inst(
        .clk(clk),
        .rst(rst),
        .read_reg1(read_instruction[19:15]),
        .read_reg2(read_instruction[24:20]),
        .write_reg(read_instruction[11:7]),
        .write_data(write_data),
        .regWrite(regWrite),
        .read_data1(read_data1),
        .read_data2(read_data2)
    );

    imm_gen imm_gen_inst(
        .instr(read_instruction),
        .imm(imm)
    );

    Control_Unit control_unit_inst(
        .opcode(read_instruction[6:0]),
        .lui(lui),
        .PcSrc(PcSrc),
        .MemRead(MemRead),
        .MemWrite(MemWrite),
        .MemToReg(MemToReg),
        .Jump(Jump),
        .Branch(Branch),
        .AluSrc1(AluSrc1),
        .AluSrc2(AluSrc2),
        .RegWrite(regWrite),
        .AluOp(AluOp)
    );

    ALU_Control alu_ctrl_inst(
    .AluOp      (AluOp),
    .funct3     (read_instruction[14:12]),
    .funct7_5   (read_instruction[30]),
    .AluControl (alu_control)
    );

    assign op1 = AluSrc2 ? pc : read_data1;
    assign op2 = AluSrc1 ? imm : read_data2;

    alu alu_inst(
        .op1(op1),
        .op2(op2),
        .alu_control(alu_control),
        .alu_result(alu_result)
    );

    dmem dmem_inst(
        .clk(clk),
        .rst(rst),
        .address(alu_result),
        .write_data(read_data2),
        .func3(read_instruction[14:12]),
        .memRead(MemRead),
        .memWrite(MemWrite),
        .read_data(read_data_mem)
    );

    assign mux1 = ((Branch & alu_result[0]) | Jump) ? imm : 4;
    assign mux2 = PcSrc ? read_data1 : pc;

    assign pc_sum = mux2 + mux1;
    assign next_pc = PcSrc ? (pc_sum & ~32'd1) : pc_sum;

    assign mux3 = MemToReg ? read_data_mem : alu_result;

    assign write_data = lui ? imm : mux3;

    assign dbg_pc         = pc;
    assign dbg_instr      = read_instruction;
    assign dbg_alu_result = alu_result;
    assign dbg_write_data = write_data;
    assign dbg_reg_write  = regWrite;
endmodule