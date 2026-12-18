`timescale 1ns/1ps
`include "riscv_defines.vh"
module control (
    input wire [6:0] opcode,
    output reg RegWrite, // 1 = write rd
    output reg MemWrite, // 1 = write data memory
    output reg ALUsrc, // 0 = rs2, 1 = imm
    output reg [1:0] ALUop, // `ALUOP_*
    output reg [1:0] WBsel, // `WB_*
    output reg Branch, // 1 = branch instruction
    output reg Jump, // 1 = jal
    output reg Jalr // 1 = jalr
);
    always @(*) begin
        // defaults: everything off
        RegWrite = 0; MemWrite = 0; ALUsrc = 0; ALUop = `ALUOP_ADD;
        WBsel = `WB_ALU; Branch = 0; Jump = 0; Jalr = 0;

        case (opcode)
            `OP_RTYPE: begin RegWrite = 1; ALUop = `ALUOP_RTYPE; end
            `OP_ITYPE: begin RegWrite = 1; ALUsrc = 1; ALUop = `ALUOP_ITYPE; end
            `OP_LOAD: begin RegWrite = 1; ALUsrc = 1; WBsel = `WB_MEM; end
            `OP_STORE: begin MemWrite = 1; ALUsrc = 1; end
            `OP_BRANCH: begin Branch = 1; end
            `OP_JAL: begin RegWrite = 1; WBsel = `WB_PC4; Jump = 1; end
            `OP_JALR: begin RegWrite = 1; ALUsrc = 1; WBsel = `WB_PC4; Jalr = 1; end
            `OP_LUI: begin RegWrite = 1; ALUsrc = 1; ALUop = `ALUOP_LUI; end
            `OP_AUIPC: begin RegWrite = 1; WBsel = `WB_PCIMM; end
        endcase
    end
endmodule
