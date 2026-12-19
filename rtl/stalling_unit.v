`timescale 1ns/1ps
`include "riscv_defines.vh"

module stalling (
    input  wire [4:0] rs1D,
    input  wire [4:0] rs2D,
    input  wire [4:0] rdE,
    input  wire [1:0] WBselE,
    input  wire       MemWriteD, // store in decode, its rs2 gets forwarded in mem instead

    output wire       StallF,
    output wire       StallD,
    output wire       FlushE
);

    wire lwStall;

    assign lwStall =
        (WBselE == `WB_MEM) &&
        (rdE != 5'd0) &&
        ((rs1D == rdE) || (rs2D == rdE) & ~MemWriteD) ;

    assign StallF = lwStall; // pc holds its value
    assign StallD = lwStall; // if/id holds, so dependent instruction waits in ID
    assign FlushE = lwStall; // ID/EX is cleared, putting bubble into EX

endmodule