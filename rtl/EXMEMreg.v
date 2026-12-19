`timescale 1ns/1ps
// EX/MEM pipeline register
// Carries the execute results and memory/writeback controls into MEM.
module exmem (
    input         clk,
    input         rst,

    input  [31:0] PCplus4_in,
    input  [31:0] PCimm_in,
    input  [31:0] ALU_out_in,
    input  [31:0] S2val_in,
    input  [4:0]  rd_in,
    input  [4:0]  rs2_in,
    input  [2:0]  fct3_in,
    input         MemWrite_in,
    input         RegWrite_in,
    input  [1:0]  WBsel_in,

    output reg [31:0] PCplus4,
    output reg [31:0] PCimm,
    output reg [31:0] ALU_out,
    output reg [31:0] S2val,
    output reg [4:0]  rd,
    output reg [4:0]  rs2,
    output reg [2:0]  fct3,
    output reg        MemWrite,
    output reg        RegWrite,
    output reg [1:0]  WBsel
);

    always @(posedge clk) begin
        if (rst) begin
            PCplus4  <= 32'b0;
            PCimm    <= 32'b0;
            ALU_out  <= 32'b0;
            S2val    <= 32'b0;
            rd       <= 5'b0;
            rs2      <= 5'b0;
            fct3    <= 3'b0;
            MemWrite <= 1'b0;
            RegWrite <= 1'b0;
            WBsel    <= 2'b0;
        end else begin
            PCplus4  <= PCplus4_in;
            PCimm    <= PCimm_in;
            ALU_out  <= ALU_out_in;
            S2val    <= S2val_in;
            rd       <= rd_in;
            rs2      <= rs2_in;
            fct3    <= fct3_in;
            MemWrite <= MemWrite_in;
            RegWrite <= RegWrite_in;
            WBsel    <= WBsel_in;
        end
    end

endmodule
