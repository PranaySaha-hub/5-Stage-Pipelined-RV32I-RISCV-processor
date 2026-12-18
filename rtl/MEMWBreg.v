`timescale 1ns/1ps
// MEM/WB pipeline register
// Carries all possible writeback values and their selection/control to WB.
module memwb (
    input         clk,
    input         rst,

    input  [31:0] PCplus4_in,
    input  [31:0] PCimm_in,
    input  [31:0] ALU_out_in,
    input  [31:0] Mem_out_in,
    input  [4:0]  rd_in,
    input         RegWrite_in,
    input  [1:0]  WBsel_in,

    output reg [31:0] PCplus4,
    output reg [31:0] PCimm,
    output reg [31:0] ALU_out,
    output reg [31:0] Mem_out,
    output reg [4:0]  rd,
    output reg        RegWrite,
    output reg [1:0]  WBsel
);

    always @(posedge clk) begin
        if (rst) begin
            PCplus4 <= 32'b0;
            PCimm   <= 32'b0;
            ALU_out <= 32'b0;
            Mem_out <= 32'b0;
            rd      <= 5'b0;
            RegWrite <= 1'b0;
            WBsel  <= 2'b0;
        end else begin
            PCplus4 <= PCplus4_in;
            PCimm   <= PCimm_in;
            ALU_out <= ALU_out_in;
            Mem_out <= Mem_out_in;
            rd      <= rd_in;
            RegWrite <= RegWrite_in;
            WBsel  <= WBsel_in;
        end
    end

endmodule
