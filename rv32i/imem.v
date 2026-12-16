module imem(
    input clk,
    input rst,
    input [31:0] read_address,
    output reg [31:0] read_instruction
);

    reg [31:0] memory [0:255];

    always @(posedge clk or posedge rst) begin
        if (rst)
            read_instruction <= 32'b0;
        else
            read_instruction <= memory[read_address[7:0]];
    end

endmodule