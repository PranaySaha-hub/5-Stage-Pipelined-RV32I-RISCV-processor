`timescale 1ns/1ps
// Self-checking testbench
//  - runs the program until it reaches the end marker (jal x0, 0 = 0000006f)
//  - compares all 32 registers and all 256 data-memory words with expected values
//  - prints PASS or FAIL
// Usage: +TEST=tests/byte_half  loads tests/byte_half.hex, .reg and .mem
//        (no +TEST: uses prog.hex, prog.reg, prog.mem)
module tb_self;
  reg clk = 0, rst = 1;
  riscv_top uut (.clk(clk), .rst(rst));
  always #5 clk = ~clk;

  localparam MAX_CYCLES = 10000;        // timeout, in case the program never ends
  reg [31:0] exp_reg [0:31];             // expected registers (unlisted ones = 0)
  reg [31:0] exp_mem [0:255];            // expected data memory (unlisted words = 0)
  reg [8*100-1:0] test;
  integer i, cycles, errs;

  initial begin
    if (!$value$plusargs("TEST=%s", test)) test = "prog";

    // start from a known state: all registers, all memory and all expected values = 0
    for (i = 0; i < 32;  i = i + 1) begin uut.rf.regs[i] = 0;  exp_reg[i] = 0; end
    for (i = 0; i < 256; i = i + 1) begin uut.dmem.mem[i] = 0; exp_mem[i] = 0; end

    #1;                                          // let instrmem's own $readmemh run first
    $readmemh({test, ".hex"}, uut.imem.mem);   // program (overwrites it)
    $readmemh({test, ".reg"}, exp_reg);        // expected registers
    $readmemh({test, ".mem"}, exp_mem);        // expected memory

    // hold reset for 3 clock edges
    repeat (3) @(posedge clk);
    #1 rst = 0;

    // run until the end marker, or give up after MAX_CYCLES
    cycles = 0;
    while (uut.instrF !== 32'h0000006f && cycles < MAX_CYCLES) begin
      @(posedge clk); #1;
      cycles = cycles + 1;
    end
    repeat (20) @(posedge clk); #1;   // pipeline: let in-flight instructions finish

    errs = 0;
    if (cycles >= MAX_CYCLES) begin
      $display("FAIL: timeout, end marker not reached after %0d cycles (pc = %h)", MAX_CYCLES, uut.PCF);
      errs = errs + 1;
    end

    // check every register (!== also catches x and z)
    for (i = 0; i < 32; i = i + 1)
      if (uut.rf.regs[i] !== exp_reg[i]) begin
        $display("FAIL: x%0d = %h, expected %h", i, uut.rf.regs[i], exp_reg[i]);
        errs = errs + 1;
      end

    // check every data-memory word
    for (i = 0; i < 256; i = i + 1)
      if (uut.dmem.mem[i] !== exp_mem[i]) begin
        $display("FAIL: mem[0x%0h] = %h, expected %h", i*4, uut.dmem.mem[i], exp_mem[i]);
        errs = errs + 1;
      end

    if (errs == 0) $display("PASS: %0s (%0d cycles)", test, cycles);
    else           $display("FAIL: %0s, %0d error(s)", test, errs);
    $finish;
  end
endmodule
