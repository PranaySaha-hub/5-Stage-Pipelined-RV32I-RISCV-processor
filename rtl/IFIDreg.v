`timescale 1ns / 1ps

module ifid (
    input  wire        clk,
    input  wire        rst,
    input  wire        stall,     // tie to 1'b0 until you add hazard detection
    input  wire flush,     // tie to 1'b0 until you add branch flushing
    input  wire [31:0] pc,
    input  wire [31:0] pcplus4,
    input  wire [31:0] instr,

    output reg  [31:0] PC,
    output reg  [31:0] PCPLUS4,
    output reg  [31:0] INSTR,     // feed this directly into your immgen module
    output wire [6:0]  opcode,
    output wire [4:0]  rd,
    output wire [2:0]  fct3,
    output wire [4:0]  rs1,
    output wire [4:0]  rs2,
    output wire [6:0]  fct7
);

    localparam [31:0] NOP = 32'h00000013; // addi x0, x0, 0

    always @(posedge clk) begin
        if (rst || flush) begin
            PC <= 32'b0;
            PCPLUS4 <= 32'b0;
            INSTR <= NOP;
        end else if (!stall) begin
            PC <= pc;
            PCPLUS4 <= pcplus4;
            INSTR <= instr;
        end
    end

    // Slice the registered instruction (replaces your standalone IR module)
    assign opcode = INSTR[6:0];
    assign rd = INSTR[11:7];
    assign fct3 = INSTR[14:12];
    assign rs1 = INSTR[19:15];
    assign rs2 = INSTR[24:20];
    assign fct7 = INSTR[31:25];

endmodule