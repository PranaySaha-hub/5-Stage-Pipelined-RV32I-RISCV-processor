`timescale 1ns / 1ps
`include "riscv_defines.vh"
module ALU(
    input wire clk ,
    input wire [1:0] ALUop,
    input wire [2:0] fnct3,
    input wire [6:0] funct7,
    input wire [31:0] S1,
    input wire [31:0] S2,
    output reg [31:0] out,
    output reg BR // branch condition (PC uses it only when Branch = 1)
    );

    always @(*) begin
        case(fnct3 ) // BR
        `F3_BEQ : BR = (S1==S2);
        `F3_BNE : BR = S1!=S2;
        `F3_BLT : BR = ($signed(S1) < $signed(S2));
        `F3_BGE : BR = ($signed(S1) >= $signed(S2));
        `F3_BLTU : BR = (S1 < S2);
        `F3_BGEU : BR = (S1 >= S2);
        default: BR = 1'b0;
        endcase
    end
    always @(*) begin
    if (ALUop == `ALUOP_LUI) out=S2;// lui type
    else if(ALUop == `ALUOP_ADD) out=S1+S2;
    else
    case(fnct3)
        `F3_ADD_SUB : out = (ALUop == `ALUOP_RTYPE && funct7[5]) ? S1-S2 : S1+S2;
        `F3_SLL : out = S1<<S2[4:0];
        `F3_SLT : out = ($signed(S1)<$signed(S2))? 32'b1 : 32'b0;
        `F3_SLTU : out=(S1<S2) ? 32'b1 : 32'b0;
        `F3_XOR : out = S1^S2;
        `F3_SRL_SRA : if(funct7[5]) out=$signed(S1)>>>S2[4:0];
                else out=S1>>S2[4:0];
        `F3_OR : out = S1|S2;
        `F3_AND : out = S1&S2;
    endcase
   end
endmodule
