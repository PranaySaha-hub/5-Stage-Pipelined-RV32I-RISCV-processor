`timescale 1ns/1ps
`include "riscv_defines.vh"
module datamem (
    input wire clk,
    input wire [31:0] addr,
    input wire we,
    input wire [31:0] In,
    input wire [2:0] fct3,
    output reg [31:0] out
);
    reg [31:0] mem [255:0];

    // store
    always @(posedge clk) begin
        if (we) begin
            if (fct3 == `F3_BYTE) begin // sb: write 1 byte
                case (addr[1:0])
                    2'b00 : mem[addr/4][7:0] <= In[7:0];
                    2'b01 : mem[addr/4][15:8] <= In[7:0];
                    2'b10 : mem[addr/4][23:16] <= In[7:0];
                    2'b11 : mem[addr/4][31:24] <= In[7:0];
                endcase
            end
            else if (fct3 == `F3_HALF) begin // sh: write 2 bytes
                if (addr[1]) mem[addr/4][31:16] <= In[15:0];
                else mem[addr/4][15:0] <= In[15:0];
            end
            else mem[addr/4] <= In; // sw: write whole word
        end
    end

    // load
    wire [31:0] word = mem[addr/4]; // full word
    wire [15:0] ld_h = addr[1] ? word[31:16] : word[15:0]; // selected half
    reg [7:0] ld_b; // selected byte

    always @(*) begin
        case (addr[1:0])
            2'b00 : ld_b = word[7:0];
            2'b01 : ld_b = word[15:8];
            2'b10 : ld_b = word[23:16];
            2'b11 : ld_b = word[31:24];
        endcase
    end

    always @(*) begin
        case (fct3)
            `F3_BYTE : out = {{24{ld_b[7]}}, ld_b}; // lb (sign-extend)
            `F3_HALF : out = {{16{ld_h[15]}}, ld_h}; // lh (sign-extend)
            `F3_BYTE_U : out = {24'b0, ld_b}; // lbu (zero-extend)
            `F3_HALF_U : out = {16'b0, ld_h}; // lhu (zero-extend)
            default : out = word; // lw
        endcase
    end
endmodule
