module imem(
    input  [31:0] read_address,
    output [31:0] read_instruction
);
    reg [31:0] memory [0:255];

    initial begin
        $readmemh("program.hex", memory);
    end

    assign read_instruction = memory[read_address[9:2]];
endmodule