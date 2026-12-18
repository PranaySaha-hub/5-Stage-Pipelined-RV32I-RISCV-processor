`timescale 1ns/1ps
// Hazard unit
// Wraps the three hazard blocks:
//   forwarding    - data hazards (EX reads a reg that MEM/WB will write)
//   stalling      - load-use hazard (1-cycle stall + bubble)
//   controlhazard - taken branch / jal / jalr (flush wrong-path instrs)
// A taken branch has priority over a load-use stall: the stalled
// instruction is on the wrong path anyway, and stalling the PC would
// lose the branch target.
module hazard_unit (
    // ID stage
    input  wire [4:0]  rs1D,
    input  wire [4:0]  rs2D,

    // EX stage
    input  wire [4:0]  rs1E,
    input  wire [4:0]  rs2E,
    input  wire [4:0]  rdE,
    input  wire [1:0]  WBselE,
    input  wire        BranchE,
    input  wire        BRE,
    input  wire        JumpE,
    input  wire        JalrE,
    input  wire [31:0] S1valE,      // rs1 value from ID/EX
    input  wire [31:0] S2valE,      // rs2 value from ID/EX

    // MEM stage
    input  wire [4:0]  rdM,
    input  wire        RegWriteM,
    input  wire [31:0] ResultM,

    // WB stage
    input  wire [4:0]  rdW,
    input  wire        RegWriteW,
    input  wire [31:0] ResultW,

    // pipeline control
    output wire        StallF,
    output wire        StallD,
    output wire        FlushD,
    output wire        FlushE,
    output wire        PCSrcE,

    // forwarded operands
    output wire [1:0]  ForwardAE,
    output wire [1:0]  ForwardBE,
    output wire [31:0] SrcAE,       // -> ALU A
    output wire [31:0] WriteDataE   // -> ALUsrc mux and EX/MEM store data
);

    wire lwStallF, lwStallD, lwFlushE;
    wire brFlushD, brFlushE;

    forwarding fwd (
        .Rs1E(rs1E), .Rs2E(rs2E),
        .RdM(rdM), .RdW(rdW),
        .RegWriteM(RegWriteM), .RegWriteW(RegWriteW),
        .ResultM(ResultM), .ResultW(ResultW),
        .Ain(S1valE), .Bin(S2valE),
        .ForwardAE(ForwardAE), .ForwardBE(ForwardBE),
        .Aout(SrcAE), .Bout(WriteDataE)
    );

    stalling stl (
        .rs1D(rs1D), .rs2D(rs2D),
        .rdE(rdE), .WBselE(WBselE),
        .StallF(lwStallF), .StallD(lwStallD), .FlushE(lwFlushE)
    );

    controlhazard chz (
        .BranchE(BranchE), .BRE(BRE), .JumpE(JumpE), .JalrE(JalrE),
        .PCSrcE(PCSrcE), .FlushD(brFlushD), .FlushE(brFlushE)
    );

    assign StallF = lwStallF & ~PCSrcE;
    assign StallD = lwStallD & ~PCSrcE;
    assign FlushD = brFlushD;
    assign FlushE = lwFlushE | brFlushE;

endmodule
