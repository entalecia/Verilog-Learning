module dmem(
    input clk,
    input rst,
    input [31:0] address,
    input [31:0] write_data,
    input func3,
    input memRead,
    input memWrite,
    output reg [31:0] read_data
);

    reg [31:0] memory [0:255];
    always @(posedge clk or posedge rst) begin
        if (rst)
            read_data <= 32'b0;
        else begin
            if (memWrite)
                case (func3)
                3'b000: memory[address] <= write_data[7:0]; // SB
                3'b001: memory[address] <= write_data[7:0]; memory[address + 1] <= write_data[15:8]; // SH
                3'b010: memory[address] <= write_data; memory[address + 1] <= write_data[15:8]; memory[address + 2] <= write_data[23:16]; memory[address + 3] <= write_data[31:24]; // SW
                endcase
            if (memRead)
                case (func3)
                3'b000: read_data = {{24{mem[addr][7]}},   mem[addr]}; // LB 
                3'b001: read_data = {{16{mem[addr+1][7]}}, mem[addr+1], mem[addr]}; // LH
                3'b010: read_data = {mem[addr+3], mem[addr+2], mem[addr+1], mem[addr]};  // LW
                3'b100: read_data = {24'b0, mem[addr]}; // LBU 
                3'b101: read_data = {16'b0, mem[addr+1], mem[addr]};// LHU 
                default: read_data = 32'b0;
                endcase
        end
    end

endmodule