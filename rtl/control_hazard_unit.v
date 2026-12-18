`timescale 1ns/1ps
module controlhazard (
    input wire BranchE,
    input wire BRE,
    input wire JumpE,
    input wire JalrE,

    output wire PCSrcE,
    output wire FlushD,
    output wire FlushE
);

    assign PCSrcE = (BranchE & BRE) | JumpE | JalrE;

    assign FlushD = PCSrcE;
    assign FlushE = PCSrcE;

endmodule