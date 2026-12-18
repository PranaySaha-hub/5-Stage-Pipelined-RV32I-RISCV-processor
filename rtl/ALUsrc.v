`timescale 1ns/1ps
module ALUsrc (
    input wire [31:0] S2val,
    input wire [31:0] imm,
    input wire sel, // from control: 0 = rs2, 1 = imm
    output wire [31:0] out
);
    assign out = sel ? imm : S2val;
endmodule
