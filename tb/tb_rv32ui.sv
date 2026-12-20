`timescale 1ns/1ps
// Runs one official riscv-tests program (rv32ui), built with a minimal environment:
//   pass -> gp (x3) = 1
//   fail -> gp = (failing test number << 1) | 1
// Both end at the marker  jal x0, 0  (0x0000006f).
// Usage: +TEST=rv32ui/add   loads add.hex (code) and add.data (initial data memory)
module tb_rv32ui;
  reg clk = 0, rst = 1;
  riscv_top uut (.clk(clk), .rst(rst));
  always #5 clk = ~clk;

  localparam MAX_CYCLES = 100000;
  reg [8*100-1:0] test;
  integer i, cycles, fd;

  initial begin
    if (!$value$plusargs("TEST=%s", test)) test = "prog";
    for (i = 0; i < 32;   i = i + 1) uut.rf.regs[i]   = 0;
    for (i = 0; i < 256;  i = i + 1) uut.dmem.mem[i]  = 0;

    #1;                                              // let instrmem's own $readmemh run first
    for (i = 0; i < 1024; i = i + 1) uut.imem.mem[i] = 0;
    $readmemh({test, ".hex"}, uut.imem.mem);         // test code
    fd = $fopen({test, ".data"}, "r");               // initial data memory, if the test has any
    if (fd) begin $fclose(fd); $readmemh({test, ".data"}, uut.dmem.mem); end

    repeat (3) @(posedge clk);
    #1 rst = 0;

    cycles = 0;
    while (uut.instrF !== 32'h0000006f && cycles < MAX_CYCLES) begin
      @(posedge clk); #1;
      cycles = cycles + 1;
    end
    repeat (20) @(posedge clk); #1;   // pipeline: let in-flight instructions finish

    if (cycles >= MAX_CYCLES)
      $display("FAIL: %0s, timeout after %0d cycles (pc = %h)", test, MAX_CYCLES, uut.PCF);
    else if (uut.rf.regs[3] === 32'd1)
      $display("PASS: %0s (%0d cycles)", test, cycles);
    else
      $display("FAIL: %0s, failed at test case %0d (gp = %h)", test, uut.rf.regs[3] >> 1, uut.rf.regs[3]);
    $finish;
  end
endmodule
