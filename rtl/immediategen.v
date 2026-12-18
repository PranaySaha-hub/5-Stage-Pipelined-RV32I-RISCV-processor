`timescale 1ns / 1ps
`include "riscv_defines.vh"
module immgen(
    input wire [31:0] instr,
    output reg [31:0] imm
    );
    wire [6:0] opcode = instr[6:0];
    always @(*) begin
        case(opcode)
            `OP_ITYPE : imm = {{20{instr[31]}}, instr[31:20]}; // I-type
            `OP_LOAD : imm = {{20{instr[31]}}, instr[31:20]}; // I-type
            `OP_STORE : imm = {{20{instr[31]}}, instr[31:25], instr[11:7]}; // S-type
            `OP_BRANCH : imm = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0}; // B-type
            `OP_JAL : imm = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0}; // J-type
            `OP_LUI : imm = {instr[31:12], 12'b0}; // U-type, lui
            `OP_AUIPC : imm = {instr[31:12], 12'b0}; // U-type, auipc
            `OP_JALR : imm = {{20{instr[31]}}, instr[31:20]}; // I-type (jalr)
            default : imm = 32'b0;
        endcase
    end
endmodule
