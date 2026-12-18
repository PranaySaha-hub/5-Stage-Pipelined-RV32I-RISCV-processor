`timescale 1ns/1ps
// ID/EX pipeline register
// Captures decoded operands, immediate, instruction fields, and controls.
// Reset and flush inject a bubble by clearing the control signals.
module idex (
    input         clk,
    input         rst,
    input         flush,

    input  [31:0] PC_in,
    input  [31:0] PCplus4_in,
    input  [31:0] S1val_in,
    input  [31:0] S2val_in,
    input  [31:0] imm_in,
    input  [4:0]  rs1_in,
    input  [4:0]  rs2_in,
    input  [4:0]  rd_in,
    input  [2:0]  fct3_in,
    input  [6:0]  fct7_in,

    input         ALUsrc_in,
    input  [1:0]  ALUop_in,
    input         Branch_in,
    input         Jump_in,
    input         Jalr_in,
    input         MemWrite_in,
    input         RegWrite_in,
    input  [1:0]  WBsel_in,

    output reg [31:0] PC,
    output reg [31:0] PCplus4,
    output reg [31:0] S1val,
    output reg [31:0] S2val,
    output reg [31:0] imm,
    output reg [4:0]  rs1,
    output reg [4:0]  rs2,
    output reg [4:0]  rd,
    output reg [2:0]  fct3,
    output reg [6:0]  fct7,

    output reg        ALUsrc,
    output reg [1:0]  ALUop,
    output reg        Branch,
    output reg        Jump,
    output reg        Jalr,
    output reg        MemWrite,
    output reg        RegWrite,
    output reg [1:0]  WBsel
);

    always @(posedge clk) begin
        if (rst || flush) begin
            // Zero data is convenient for waveforms; zero controls are what
            // make the invalid instruction harmless (a pipeline bubble).
            PC       <= 32'b0;
            PCplus4  <= 32'b0;
            S1val    <= 32'b0;
            S2val    <= 32'b0;
            imm      <= 32'b0;
            rs1      <= 5'b0;
            rs2      <= 5'b0;
            rd       <= 5'b0;
            fct3     <= 3'b0;
            fct7     <= 7'b0;
            ALUsrc   <= 1'b0;
            ALUop    <= 2'b0;
            Branch   <= 1'b0;
            Jump     <= 1'b0;
            Jalr     <= 1'b0;
            MemWrite <= 1'b0;
            RegWrite <= 1'b0;
            WBsel    <= 2'b0;
        end else begin
            PC       <= PC_in;
            PCplus4  <= PCplus4_in;
            S1val    <= S1val_in;
            S2val    <= S2val_in;
            imm      <= imm_in;
            rs1      <= rs1_in;
            rs2      <= rs2_in;
            rd       <= rd_in;
            fct3     <= fct3_in;
            fct7     <= fct7_in;
            ALUsrc   <= ALUsrc_in;
            ALUop    <= ALUop_in;
            Branch   <= Branch_in;
            Jump     <= Jump_in;
            Jalr     <= Jalr_in;
            MemWrite <= MemWrite_in;
            RegWrite <= RegWrite_in;
            WBsel    <= WBsel_in;
        end
    end

endmodule
