`timescale 1ns/1ps
// Self-checking testbench for the 5-stage pipelined RISC-V core
//   Part 1: directed test  (hand-written program, known answers)
//   Part 2: random tests   (random instructions, checked against a reference model)
// Change seed from the command line with +seed=<number>
module tb_riscv_top;

    reg clk = 0;
    reg rst = 1;

    riscv_top dut (.clk(clk), .rst(rst));

    always #5 clk = ~clk;

    integer errors = 0;

    // =====================================================================
    // Part 1 helper: compare a register with its expected value
    // =====================================================================
    task check(input [4:0] r, input [31:0] exp);
        begin
            if (dut.rf.regs[r] === exp)
                $display("PASS  x%0d = %0h", r, dut.rf.regs[r]);
            else begin
                $display("FAIL  x%0d = %0h (expected %0h)", r, dut.rf.regs[r], exp);
                errors = errors + 1;
            end
        end
    endtask

    // =====================================================================
    // Part 2: random test
    // =====================================================================
    localparam ROUNDS = 5;     // number of random programs
    localparam N      = 200;   // instructions per program

    integer seed = 1;
    reg [31:0] ref_regs [0:31];   // reference model registers
    reg [31:0] ref_mem  [0:15];   // reference model data memory (64 bytes)

    // execute one ALU op in the reference model
    function [31:0] alu_ref(input [2:0] f3, input funct7_bit5, input [31:0] a, input [31:0] b);
        begin
            case (f3)
                3'b000: alu_ref = funct7_bit5 ? a - b : a + b;
                3'b001: alu_ref = a << b[4:0];
                3'b010: alu_ref = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
                3'b011: alu_ref = (a < b) ? 32'd1 : 32'd0;
                3'b100: alu_ref = a ^ b;
                3'b101: if (funct7_bit5) alu_ref = $signed(a) >>> b[4:0];
                        else         alu_ref = a >> b[4:0];
                3'b110: alu_ref = a | b;
                3'b111: alu_ref = a & b;
            endcase
        end
    endfunction

    task random_round(input integer round);
        integer i, k, kind, round_err;
        reg [4:0]  rd, rs1, rs2;
        reg [2:0]  f3;
        reg [6:0]  f7;
        reg [11:0] imm;
        reg [31:0] v, res;
        begin
            // ---- reset the core ----
            rst = 1;
            repeat (3) @(posedge clk);

            // ---- random starting registers and memory (same in DUT and model) ----
            ref_regs[0] = 0;
            for (k = 1; k < 32; k = k + 1) begin // regfile can hold 32 values at a time 
                v = $random(seed);
                dut.rf.regs[k] = v;  ref_regs[k] = v;
            end
            for (k = 0; k < 16; k = k + 1) begin // data memory is big storage for data 
                v = $random(seed);
                dut.dmem.mem[k] = v; ref_mem[k] = v;
            end

            // ---- generate random program + run it on the model ----
            for (i = 0; i < N; i = i + 1) begin
                kind = {$random(seed)} % 10;
                rd   = 1 + {$random(seed)} % 7;   // x1..x7 -> lots of hazards
                rs1  = {$random(seed)} % 8;       // x0..x7
                rs2  = {$random(seed)} % 8;
                f3   = $random(seed);
                imm  = $random(seed);

                if (kind < 4) begin                       // R-type
                    f7 = ((f3 == 3'b000 || f3 == 3'b101) && ($random(seed) & 1)) ? 7'h20 : 7'h00;
                    dut.imem.mem[i] = {f7, rs2, rs1, f3, rd, 7'b0110011};
                    res = alu_ref(f3, f7[5], ref_regs[rs1], ref_regs[rs2]);
                    ref_regs[rd] = res;
                end
                else if (kind < 7) begin                  // I-type
                    if (f3 == 3'b001)      imm = {7'h00, imm[4:0]};               // slli
                    else if (f3 == 3'b101) imm = {imm[10] ? 7'h20 : 7'h00, imm[4:0]}; // srli/srai
                    dut.imem.mem[i] = {imm, rs1, f3, rd, 7'b0010011};
                    res = alu_ref(f3, (f3 == 3'b101) & imm[10],
                                  ref_regs[rs1], {{20{imm[11]}}, imm});
                    ref_regs[rd] = res;
                end
                else if (kind < 9) begin                  // lw rd, off(x0)
                    imm = ({$random(seed)} % 16) * 4;
                    dut.imem.mem[i] = {imm, 5'd0, 3'b010, rd, 7'b0000011};
                    ref_regs[rd] = ref_mem[imm / 4];
                end
                else begin                                // sw rs2, off(x0)
                    imm = ({$random(seed)} % 16) * 4;
                    dut.imem.mem[i] = {imm[11:5], rs2, 5'd0, 3'b010, imm[4:0], 7'b0100011};
                    ref_mem[imm / 4] = ref_regs[rs2];
                end
            end
            dut.imem.mem[N] = 32'h0000006F;               // halt: jal x0, 0

            // ---- run the core ----
            @(negedge clk) rst = 0;
            repeat (2 * N + 20) @(posedge clk);

            // ---- compare core vs model ----
            round_err = 0;
            for (k = 0; k < 32; k = k + 1)
                if (dut.rf.regs[k] !== ref_regs[k]) begin
                    $display("  FAIL  x%0d = %h (expected %h)", k, dut.rf.regs[k], ref_regs[k]);
                    round_err = round_err + 1;
                end
            for (k = 0; k < 16; k = k + 1)
                if (dut.dmem.mem[k] !== ref_mem[k]) begin
                    $display("  FAIL  mem[%0d] = %h (expected %h)", k, dut.dmem.mem[k], ref_mem[k]);
                    round_err = round_err + 1;
                end

            if (round_err == 0) $display("PASS  random round %0d (%0d instructions)", round, N);
            else                $display("FAIL  random round %0d (%0d mismatches)", round, round_err);
            errors = errors + round_err;
        end
    endtask

    // =====================================================================
    // Main
    // =====================================================================
    integer r;
    initial begin
        if ($value$plusargs("seed=%d", seed)) ;

        // ---------------- Part 1: directed program ----------------
        #1;
        dut.imem.mem[0]  = 32'h00500093; // 00: addi x1, x0, 5
        dut.imem.mem[1]  = 32'h00308113; // 04: addi x2, x1, 3     forward from MEM
        dut.imem.mem[2]  = 32'h002081B3; // 08: add  x3, x1, x2    forward from MEM + WB
        dut.imem.mem[3]  = 32'h40208233; // 0c: sub  x4, x1, x2
        dut.imem.mem[4]  = 32'h00302023; // 10: sw   x3, 0(x0)
        dut.imem.mem[5]  = 32'h00002283; // 14: lw   x5, 0(x0)
        dut.imem.mem[6]  = 32'h00128333; // 18: add  x6, x5, x1    load-use stall
        dut.imem.mem[7]  = 32'h00630463; // 1c: beq  x6, x6, +8    taken
        dut.imem.mem[8]  = 32'h06300393; // 20: addi x7, x0, 99    must be flushed
        dut.imem.mem[9]  = 32'h00C0046F; // 24: jal  x8, +12
        dut.imem.mem[10] = 32'h06300393; // 28: addi x7, x0, 99    must be flushed
        dut.imem.mem[11] = 32'h06300393; // 2c: addi x7, x0, 99    skipped
        dut.imem.mem[12] = 32'h03C00493; // 30: addi x9, x0, 60
        dut.imem.mem[13] = 32'h00048567; // 34: jalr x10, 0(x9)    jump to 0x3c
        dut.imem.mem[14] = 32'h06300393; // 38: addi x7, x0, 99    must be flushed
        dut.imem.mem[15] = 32'h00000597; // 3c: auipc x11, 0
        dut.imem.mem[16] = 32'h0000006F; // 40: jal x0, 0          halt (loop)

        #20 rst = 0;
        repeat (50) @(posedge clk);

        $display("---- directed test ----");
        check(1,  32'd5);
        check(2,  32'd8);
        check(3,  32'd13);
        check(4,  32'hFFFFFFFD);   // 5 - 8 = -3
        check(5,  32'd13);
        check(6,  32'd18);
        check(7,  32'd0);          // 0 = all wrong-path instrs flushed
        check(8,  32'h28);         // jal link
        check(9,  32'h3C);
        check(10, 32'h38);         // jalr link
        check(11, 32'h3C);         // auipc

        // ---------------- Part 2: random programs ----------------
        $display("---- random tests (seed = %0d) ----", seed);
        for (r = 1; r <= ROUNDS; r = r + 1)
            random_round(r);

        if (errors == 0) $display("==== ALL TESTS PASSED ====");
        else             $display("==== %0d TEST(S) FAILED ====", errors);
        $finish;
    end

endmodule
