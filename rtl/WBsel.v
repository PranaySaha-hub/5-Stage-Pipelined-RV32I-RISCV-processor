`timescale 1ns/1ps
`include "riscv_defines.vh"
module WBsel (
    input wire [31:0] DATAmem,
    input wire [31:0] ALU_out,
    input wire [31:0] PCplus,
    input wire [31:0] PCimm,
    input wire [1:0] wbsel, // from control: `WB_*
    output reg [31:0] sel
);
    always @(*) begin
    case (wbsel)
     `WB_MEM : sel = DATAmem;
     `WB_PC4 : sel = PCplus;
     `WB_PCIMM : sel = PCimm;
     default : sel = ALU_out; // `WB_ALU
    endcase
    end
endmodule
