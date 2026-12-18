`timescale 1ns / 1ps
module RegFile(
    input wire clk,
    input wire we, // RegWrite, from Control
    input wire [4:0] S1reg, // rs1
    input wire [4:0] S2reg, // rs2
    input wire [4:0] WBreg, // rd
    input wire [31:0] WBvalue, // from WBsel
    output wire [31:0] S1val,
    output wire [31:0] S2val
    );

    reg [31:0] regs[31:0];

    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1)
            regs[i] = 32'b0;
    end

    // Combinational reads
    assign S1val = (S1reg == 5'd0) ? 32'b0 : regs[S1reg];
    assign S2val = (S2reg == 5'd0) ? 32'b0 : regs[S2reg];

    // Synchronous write on fallling edge (negedge) , read will be on posedge by pipeline register 
    always @(negedge clk) begin
        if (we && (WBreg != 5'd0))
            regs[WBreg] <= WBvalue;
    end
endmodule
