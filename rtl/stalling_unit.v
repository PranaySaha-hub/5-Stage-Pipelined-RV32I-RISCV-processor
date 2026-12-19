`timescale 1ns/1ps
`include "riscv_defines.vh"

module stalling (
    input  wire [4:0] rs1D,
    input  wire [4:0] rs2D,
    input  wire [4:0] rdE,
    input  wire [1:0] WBselE,

    output wire       StallF,
    output wire       StallD,
    output wire       FlushE
);

    wire lwStall;

    assign lwStall =
        (WBselE == `WB_MEM) &&
        (rdE != 5'd0) &&
        ((rs1D == rdE) || (rs2D == rdE));

    assign StallF = lwStall;
    assign StallD = lwStall;
    assign FlushE = lwStall;

endmodule