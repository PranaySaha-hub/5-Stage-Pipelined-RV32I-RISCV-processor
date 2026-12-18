`timescale 1ns/1ps
module instrmem(
    input wire [31:0] addr,
    output wire [31:0] instr
);
    reg [31:0] mem [0:1023];  // CHANGED: 1024 words (4 KB) for the rv32ui tests

    initial $readmemh("prog.hex",mem);
    assign instr=mem[addr[31:2]];
endmodule
