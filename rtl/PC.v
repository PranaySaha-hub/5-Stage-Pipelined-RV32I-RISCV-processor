`timescale 1ns/1ps
module PC(
    input wire clk,
    input wire rst,
    input wire stall, // StallF
    input wire PCSrcE, // branch/jump taken (decided in EX)
    input wire [31:0] PCTargetE, // pc+imm or (rs1+imm)&~1 for jalr
    output reg [31:0] nextprgm,
    output wire [31:0] PCplus4
);
    assign PCplus4 = nextprgm+4;

    always @(posedge clk) begin
        if(rst)
            nextprgm<=32'b0;
        else if(PCSrcE)
            nextprgm<=PCTargetE; // branch wins over stall
        else if(!stall)
            nextprgm<=PCplus4; // normal next program
    end
endmodule
