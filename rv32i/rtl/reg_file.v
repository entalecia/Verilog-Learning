module reg_file(
    input  clk, rst,
    input  [4:0] read_reg1,
    input  [4:0] read_reg2,
    input  [4:0] write_reg,
    input  [31:0] write_data,
    input  regWrite,
    output [31:0] read_data1,
    output [31:0] read_data2
);
    reg [31:0] registers [31:0];

    assign read_data1 = registers[read_reg1];
    assign read_data2 = registers[read_reg2];

    integer i;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1) begin
                registers[i] <= 32'b0;
            end
        end else if (regWrite && write_reg != 5'd0) begin // x0 is hardwired to zero
            registers[write_reg] <= write_data;
        end
    end

endmodule