`ifndef RISCV_DEFINES_VH
`define RISCV_DEFINES_VH

// opcodes
`define OP_RTYPE 7'b0110011 // add, sub, sll, slt ...
`define OP_ITYPE 7'b0010011 // addi, slti, xori ...
`define OP_LOAD 7'b0000011 // lb, lh, lw, lbu, lhu
`define OP_STORE 7'b0100011 // sb, sh, sw
`define OP_BRANCH 7'b1100011 // beq, bne, blt, bge, bltu, bgeu
`define OP_JAL 7'b1101111
`define OP_JALR 7'b1100111
`define OP_LUI 7'b0110111
`define OP_AUIPC 7'b0010111

// funct3 alu
`define F3_ADD_SUB 3'b000
`define F3_SLL 3'b001
`define F3_SLT 3'b010
`define F3_SLTU 3'b011
`define F3_XOR 3'b100
`define F3_SRL_SRA 3'b101
`define F3_OR 3'b110
`define F3_AND 3'b111

// funct3 branch
`define F3_BEQ 3'b000
`define F3_BNE 3'b001
`define F3_BLT 3'b100
`define F3_BGE 3'b101
`define F3_BLTU 3'b110
`define F3_BGEU 3'b111

// funct3 load/store
`define F3_BYTE 3'b000 // lb / sb
`define F3_HALF 3'b001 // lh / sh
`define F3_WORD 3'b010 // lw / sw
`define F3_BYTE_U 3'b100 // lbu
`define F3_HALF_U 3'b101 // lhu

// ALUop
`define ALUOP_ADD 2'b00 // load/store/jalr/auipc
`define ALUOP_LUI 2'b01 // pass imm
`define ALUOP_RTYPE 2'b10
`define ALUOP_ITYPE 2'b11

// writeback select
`define WB_ALU 2'b00
`define WB_MEM 2'b01
`define WB_PC4 2'b10 // jal/jalr link
`define WB_PCIMM 2'b11 // auipc

`endif
