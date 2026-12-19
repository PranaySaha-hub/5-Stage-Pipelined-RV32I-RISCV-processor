`timescale 1ns/1ps
module instrmem(
    input wire [31:0] addr,
    output wire [31:0] instr
);
    reg [31:0] mem [0:1023]; 

    initial $readmemh("prog.hex",mem);
    assign instr=mem[addr[31:2]];
endmodule
