`timescale 1ns/1ps
module forwarding(
    input wire [4:0] Rs1E,
    input wire [4:0] Rs2E,
    input wire [4:0] RdM,
    input wire [4:0] RdW,
    input wire RegWriteM,
    input wire RegWriteW,
    input wire [31:0] ResultM, // value mem stage instr will write back
    input wire [31:0] ResultW, // final wb value
    input wire [31:0] Ain, // S1val from idex
    input wire [31:0] Bin, // S2val from idex
    input wire [4:0] Rs2M, // rs2 of store in mem stage
    input wire MemWriteM,

    output reg [1:0] ForwardAE,
    output reg [1:0] ForwardBE,
    output reg [31:0] Aout,
    output reg [31:0] Bout,
    output reg ForwardM // store in mem needs data from load in wb
);
    // mem stage gets priority since its the newer value
    always @(*) begin
        if(RegWriteM && (RdM!=5'd0) && (Rs1E==RdM))
            ForwardAE=2'b10; // forward from memory
        else if(RegWriteW && (RdW!=5'd0) && (Rs1E==RdW))
            ForwardAE=2'b01; // forward from writeback
        else
            ForwardAE=2'b00; // no forwarding
    end

    always @(*) begin
        
        if(RegWriteM && (RdM!=5'd0) && (Rs2E==RdM))
            ForwardBE=2'b10;
        else if(RegWriteW && (RdW!=5'd0) && (Rs2E==RdW))
            ForwardBE=2'b01;
        else
            ForwardBE=2'b00;
    end

    always @(*) begin 
        ForwardM=MemWriteM & RegWriteW & (RdW!=5'd0) & (RdW==Rs2M);
    end

    always @(*) begin
        case(ForwardAE)
            2'b10: Aout=ResultM;
            2'b01: Aout=ResultW;
            default: Aout=Ain;
        endcase

        case(ForwardBE)
            2'b10: Bout=ResultM;
            2'b01: Bout=ResultW;
            default: Bout=Bin;
        endcase
    end

endmodule
