`timescale 1ns/1ps
// Program counter (IF stage)
// Branch/jump decisions are made in EX; the target comes back as PCTargetE.
// Redirect (PCSrcE) has priority over stall.
module PC(
    input  wire        clk,
    input  wire        rst,
    input  wire        stall,       // StallF from hazard unit
    input  wire        PCSrcE,      // 1 = take branch/jump resolved in EX
    input  wire [31:0] PCTargetE,   // branch/jal: PC_E+imm, jalr: (rs1+imm)&~1
    output reg  [31:0] nextprgm,    // current PC (fetch address)
    output wire [31:0] PCplus4
);
    assign PCplus4 = nextprgm + 4;

    always @(posedge clk) begin
        if (rst)
            nextprgm <= 32'b0;
        else if (PCSrcE)
            nextprgm <= PCTargetE;
        else if (!stall)
            nextprgm <= PCplus4;
    end
endmodule
