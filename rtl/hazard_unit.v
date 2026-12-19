`timescale 1ns/1ps
// hazard unit = forwarding + stalling + control hazard
module hazard_unit (
    // decode
    input wire [4:0] rs1D,
    input wire [4:0] rs2D,
    input wire MemWriteD,

    // execute
    input wire [4:0] rs1E,
    input wire [4:0] rs2E,
    input wire [4:0] rdE,
    input wire [1:0] WBselE,
    input wire BranchE,
    input wire BRE,
    input wire JumpE,
    input wire JalrE,
    input wire [31:0] S1valE,
    input wire [31:0] S2valE,

    // memory
    input wire [4:0] rdM,
    input wire [4:0] rs2M,
    input wire RegWriteM,
    input wire MemWriteM,
    input wire [31:0] ResultM,

    // writeback
    input wire [4:0] rdW,
    input wire RegWriteW,
    input wire [31:0] ResultW,

    output wire StallF,
    output wire StallD,
    output wire FlushD,
    output wire FlushE,
    output wire PCSrcE,

    output wire [1:0] ForwardAE,
    output wire [1:0] ForwardBE,
    output wire ForwardM, // 1 = store data in mem comes from ResultW
    output wire [31:0] SrcAE, // to alu A
    output wire [31:0] WriteDataE // to ALUsrc mux and store data
);

    wire lwStallF, lwStallD, lwFlushE;
    wire brFlushD, brFlushE;

    forwarding fwd (.Rs1E(rs1E), .Rs2E(rs2E), .RdM(rdM), .RdW(rdW),
        .RegWriteM(RegWriteM), .RegWriteW(RegWriteW),
        .ResultM(ResultM), .ResultW(ResultW),
        .Ain(S1valE), .Bin(S2valE),
        .Rs2M(rs2M), .MemWriteM(MemWriteM),
        .ForwardAE(ForwardAE), .ForwardBE(ForwardBE),
        .Aout(SrcAE), .Bout(WriteDataE), .ForwardM(ForwardM));

    stalling stl (.rs1D(rs1D), .rs2D(rs2D), .rdE(rdE), .WBselE(WBselE), .MemWriteD(MemWriteD),
        .StallF(lwStallF), .StallD(lwStallD), .FlushE(lwFlushE));

    controlhazard chz (.BranchE(BranchE), .BRE(BRE), .JumpE(JumpE), .JalrE(JalrE),
        .PCSrcE(PCSrcE), .FlushD(brFlushD), .FlushE(brFlushE));

    // if branch is taken dont stall, instr in decode is wrong path anyway
    // (stalling pc here would lose the branch target)
    assign StallF = lwStallF & ~PCSrcE;
    assign StallD = lwStallD & ~PCSrcE;
    assign FlushD = brFlushD;
    assign FlushE = lwFlushE | brFlushE;

endmodule
