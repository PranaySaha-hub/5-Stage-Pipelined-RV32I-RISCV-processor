`timescale 1ns/1ps
`include "riscv_defines.vh"
module riscv_top(
    input wire clk,
    input wire rst
);

    // hazard signals
    wire StallF, StallD, FlushD, FlushE, PCSrcE;
    wire [1:0] ForwardAE, ForwardBE;
    wire ForwardM;

    // ---- IF ----
    wire [31:0] PCF, PCplus4F, instrF;
    wire [31:0] PCTargetE;

    PC pc_u (.clk(clk), .rst(rst), .stall(StallF), .PCSrcE(PCSrcE),
        .PCTargetE(PCTargetE), .nextprgm(PCF), .PCplus4(PCplus4F));
    instrmem imem (.addr(PCF), .instr(instrF));

    // IF/ID
    wire [31:0] PCD, PCplus4D, instrD;
    wire [6:0] opcodeD, fct7D;
    wire [4:0] rdD, rs1D, rs2D;
    wire [2:0] fct3D;

    ifid ifid_r (.clk(clk), .rst(rst), .stall(StallD), .flush(FlushD),
        .pc(PCF), .pcplus4(PCplus4F), .instr(instrF),
        .PC(PCD), .PCPLUS4(PCplus4D), .INSTR(instrD),
        .opcode(opcodeD), .rd(rdD), .fct3(fct3D),
        .rs1(rs1D), .rs2(rs2D), .fct7(fct7D));

    // ---- ID ----
    wire RegWriteD, MemWriteD, ALUsrcD, BranchD, JumpD, JalrD;
    wire [1:0] ALUopD, WBselD;
    wire [31:0] immD, S1valD, S2valD;

    // from WB stage
    wire RegWriteW;
    wire [4:0] rdW;
    wire [31:0] ResultW;

    control ctrl (.opcode(opcodeD), .RegWrite(RegWriteD), .MemWrite(MemWriteD),
        .ALUsrc(ALUsrcD), .ALUop(ALUopD), .WBsel(WBselD),
        .Branch(BranchD), .Jump(JumpD), .Jalr(JalrD));
    immgen immg (.instr(instrD), .imm(immD));
    RegFile rf (.clk(clk), .we(RegWriteW), .S1reg(rs1D), .S2reg(rs2D),
        .WBreg(rdW), .WBvalue(ResultW), .S1val(S1valD), .S2val(S2valD));

    // ID/EX
    wire [31:0] PCE, PCplus4E, S1valE, S2valE, immE;
    wire [4:0] rs1E, rs2E, rdE;
    wire [2:0] fct3E;
    wire [6:0] fct7E;
    wire ALUsrcE, BranchE, JumpE, JalrE, MemWriteE, RegWriteE;
    wire [1:0] ALUopE, WBselE;

    idex idex_r (.clk(clk), .rst(rst), .flush(FlushE),
        .PC_in(PCD), .PCplus4_in(PCplus4D),
        .S1val_in(S1valD), .S2val_in(S2valD), .imm_in(immD),
        .rs1_in(rs1D), .rs2_in(rs2D), .rd_in(rdD),
        .fct3_in(fct3D), .fct7_in(fct7D),
        .ALUsrc_in(ALUsrcD), .ALUop_in(ALUopD),
        .Branch_in(BranchD), .Jump_in(JumpD), .Jalr_in(JalrD),
        .MemWrite_in(MemWriteD), .RegWrite_in(RegWriteD), .WBsel_in(WBselD),
        .PC(PCE), .PCplus4(PCplus4E),
        .S1val(S1valE), .S2val(S2valE), .imm(immE),
        .rs1(rs1E), .rs2(rs2E), .rd(rdE),
        .fct3(fct3E), .fct7(fct7E),
        .ALUsrc(ALUsrcE), .ALUop(ALUopE),
        .Branch(BranchE), .Jump(JumpE), .Jalr(JalrE),
        .MemWrite(MemWriteE), .RegWrite(RegWriteE), .WBsel(WBselE));

    // ---- EX ----
    wire [31:0] SrcAE, WriteDataE, SrcBE, ALU_outE, PCimmE;
    wire BRE;

    // from MEM stage
    wire RegWriteM, MemWriteM;
    wire [4:0] rdM, rs2M;
    wire [31:0] ResultM;

    hazard_unit hzd (.rs1D(rs1D), .rs2D(rs2D), .MemWriteD(MemWriteD),
        .rs1E(rs1E), .rs2E(rs2E), .rdE(rdE), .WBselE(WBselE),
        .BranchE(BranchE), .BRE(BRE), .JumpE(JumpE), .JalrE(JalrE),
        .S1valE(S1valE), .S2valE(S2valE),
        .rdM(rdM), .rs2M(rs2M), .RegWriteM(RegWriteM), .MemWriteM(MemWriteM), .ResultM(ResultM),
        .rdW(rdW), .RegWriteW(RegWriteW), .ResultW(ResultW),
        .StallF(StallF), .StallD(StallD), .FlushD(FlushD), .FlushE(FlushE),
        .PCSrcE(PCSrcE), .ForwardAE(ForwardAE), .ForwardBE(ForwardBE), .ForwardM(ForwardM),
        .SrcAE(SrcAE), .WriteDataE(WriteDataE));

    ALUsrc asrc (.S2val(WriteDataE), .imm(immE), .sel(ALUsrcE), .out(SrcBE));
    ALU alu (.clk(clk), .ALUop(ALUopE), .fnct3(fct3E), .funct7(fct7E),
        .S1(SrcAE), .S2(SrcBE), .out(ALU_outE), .BR(BRE));

    assign PCimmE = PCE+immE; // branch, jal, auipc
    assign PCTargetE = JalrE ? {ALU_outE[31:1], 1'b0} : PCimmE; // jalr target has to be even

    // EX/MEM
    wire [31:0] PCplus4M, PCimmM, ALU_outM, WriteDataM;
    wire [2:0] fct3M;
    wire [1:0] WBselM;

    // store data is the forwarded rs2 (WriteDataE) not S2valE
    exmem exmem_r (.clk(clk), .rst(rst),
        .PCplus4_in(PCplus4E), .PCimm_in(PCimmE), .ALU_out_in(ALU_outE),
        .S2val_in(WriteDataE), .rd_in(rdE), .rs2_in(rs2E), .fct3_in(fct3E),
        .MemWrite_in(MemWriteE), .RegWrite_in(RegWriteE), .WBsel_in(WBselE),
        .PCplus4(PCplus4M), .PCimm(PCimmM), .ALU_out(ALU_outM),
        .S2val(WriteDataM), .rd(rdM), .rs2(rs2M), .fct3(fct3M),
        .MemWrite(MemWriteM), .RegWrite(RegWriteM), .WBsel(WBselM));

    // ---- MEM ----
    wire [31:0] Mem_outM, StoreDataM;

    // lw then sw of same reg: loaded value is in wb now, use that
    assign StoreDataM = ForwardM ? ResultW : WriteDataM;

    datamem dmem (.clk(clk), .addr(ALU_outM), .we(MemWriteM), .In(StoreDataM),
        .fct3(fct3M), .out(Mem_outM));

    // value to forward from mem stage. loads not included, stall handles them
    assign ResultM = (WBselM == `WB_PC4) ? PCplus4M :
                     (WBselM == `WB_PCIMM) ? PCimmM : ALU_outM;

    // MEM/WB
    wire [31:0] PCplus4W, PCimmW, ALU_outW, Mem_outW;
    wire [1:0] WBselW;

    memwb memwb_r (.clk(clk), .rst(rst),
        .PCplus4_in(PCplus4M), .PCimm_in(PCimmM), .ALU_out_in(ALU_outM),
        .Mem_out_in(Mem_outM), .rd_in(rdM),
        .RegWrite_in(RegWriteM), .WBsel_in(WBselM),
        .PCplus4(PCplus4W), .PCimm(PCimmW), .ALU_out(ALU_outW),
        .Mem_out(Mem_outW), .rd(rdW),
        .RegWrite(RegWriteW), .WBsel(WBselW));

    // ---- WB ----
    WBsel wbs (.DATAmem(Mem_outW), .ALU_out(ALU_outW), .PCplus(PCplus4W),
        .PCimm(PCimmW), .wbsel(WBselW), .sel(ResultW));

endmodule
