# 5-Stage Pipelined RV32I RISC-V Processor
 
A 5-stage pipelined RISC-V processor written in Verilog. It supports all 37 RV32I base instructions and handles data and control hazards with forwarding, load-use stalls and branch/jump flushing.
 
This is the pipelined version of my [single-cycle RV32I processor](https://github.com/PranaySaha-hub/RV32I-Single-Cycle-Processor).
 
## Pipeline Datapath
 ![Pipelined datapath](pipeline_datapath.png)

## Pipeline
| Stage | What happens | Modules |
| --- | --- | --- |
| IF | Fetch the instruction at PC, compute PC + 4 | `PC.v`, `instrmem.v` |
| ID | Split the instruction, read registers, build the immediate, generate control signals | `IFIDreg.v`, `control.v`, `immediategen.v`, `registerfile.v` |
| EX | Forwarding, ALU, branch compare, PC + imm, branch/jump decision | `IDEXreg.v`, `forwarding_unit.v`, `ALUsrc.v`, `alu.v` |
| MEM | Load or store (byte, half-word, word) | `EXMEMreg.v`, `datamem.v` |
| WB | Pick the value written to rd: ALU result, load data, PC + 4 or PC + imm | `MEMWBreg.v`, `WBsel.v` |
 
`topmodule.v` connects all the stages, and `riscv_defines.vh` holds the opcode, funct3, ALUop and WBsel names.

The control unit decodes each instruction once in ID. Its signals travel down the pipeline registers with the instruction, along with the instruction's own PC + 4 and PC + imm.
 
## Hazard handling
 
| Hazard | Solution | Cost | Without it |
| --- | --- | --- | --- |
| Result needed by the next 1 or 2 instructions | Forwarding from MEM and WB into the ALU inputs (`forwarding_unit.v`) | 0 cycles | Stall until the value is written back: 2 cycles (next instruction), 1 cycle (2 instructions later) |
| Register read in the same cycle it is written | Register file writes on the falling clock edge | 0 cycles | 1 stall cycle |
| Load followed by an instruction that uses its result (except as store data) | Stall IF and ID for one cycle and insert a bubble (`stalling_unit.v`) | 1 cycle | Wrong result: the old register value is used |
| Load followed by a store of the loaded value | Forward the loaded value from WB to the data memory write input in MEM (`ForwardM` in `forwarding_unit.v`) | 0 cycles | 1 stall cycle |
| Taken branch, `jal` or `jalr` | Resolved in EX; the 2 wrong-path instructions are flushed (`control_hazard_unit.v`) | 2 cycles | Wrong result: the 2 wrong-path instructions run |
 
`hazard_unit.v` combines the three units. A few design details:
 
- The value forwarded from MEM (`ResultM`) is the ALU result, PC + 4 or PC + imm, so an instruction right after `jal`, `jalr` or `auipc` gets the correct value.
- Store data comes from the forwarded rs2, so `add x1, ...` followed by `sw x1, ...` stores the new value.
- If a branch is taken in the same cycle as a load-use stall, the branch wins, because the stalled instruction is on the wrong path anyway.
- The `jalr` target has bit 0 cleared, as the spec requires.
 
## Supported instructions
 
| Type | Instructions |
| --- | --- |
| R-type | add, sub, sll, slt, sltu, xor, srl, sra, or, and |
| I-type ALU | addi, slti, sltiu, xori, ori, andi, slli, srli, srai |
| Loads | lb, lh, lw, lbu, lhu |
| Stores | sb, sh, sw |
| Branches | beq, bne, blt, bge, bltu, bgeu |
| Jumps | jal, jalr |
| Upper immediate | lui, auipc |
 
`fence`, `fence.i`, `ecall`, `ebreak` and CSRs are not implemented.
 
Memories: 4 KB instruction memory and 1 KB data memory (separate, Harvard style).
 
## Verification

| Tests | What they check | Result |
| --- | --- | --- |
| `tb/tb_riscv_top.v`, directed part | One program that hits every hazard: forwarding from MEM and WB, a load-use stall, a taken branch, `jal` and `jalr` flushes, and `auipc`. Also checks that no wrong-path instruction wrote a register. | Pass |
| `tb/tb_riscv_top.v`, random part | 5 programs of 200 random ALU, load and store instructions using only x1–x7, so most instructions depend on recent results. Checked against a reference model, comparing all registers and data memory. | Pass |
| Official riscv-tests (rv32ui) | 41 tests from the RISC-V test suite (`fence_i` and `ma_data` excluded: no self-modifying code or trap support) | 41 / 41 pass |
| Directed + random programs (`tests/`, `gen_random.py`) | 3 directed and 200 random programs covering all 37 instructions, including branches, jumps and byte/half-word accesses, checked against a Python RV32I model | 203 / 203 pass |

`tb/tb_self.sv` and `tb/tb_rv32ui.sv` run each program until the end marker (`jal x0, 0`) is fetched, wait for the pipeline to drain, then check the result and print PASS or FAIL. The rv32ui tests use a minimal test environment, since the core has no CSRs or `ecall`: a passing test sets x3 = 1, a failing one sets x3 to the failing test number. The test cases and expected values are the official ones.

## Run it

Needs [Icarus Verilog](https://bleyer.org/icarus/), and Python for the test scripts. From the repository folder:

```bash
# main testbench (directed + random); change the seed with +seed=<number>
iverilog -g2012 -I rtl -o sim rtl/*.v tb/tb_riscv_top.v
vvp sim

# official rv32ui tests
python run_tests.py --rv32ui

# directed + random program tests
python gen_random.py 200
python run_tests.py
```

## FPGA results

Synthesized and implemented in Vivado for an Artix-7 xc7a100t, with a 10 ns (100 MHz) clock constraint, compared with my single-cycle version.

| | Single-cycle | 5-stage pipeline |
| --- | --- | --- |
| LUTs | 715 | 901 |
| Flip-flops | 31 | 571 |
| LUTs used as memory | 172 | 172 |
| Worst slack at 10 ns | −1.397 ns (fails) | +0.299 ns (meets) |
| Approx. Fmax | ~88 MHz | ~103 MHz |

- Most of the extra flip-flops are the four pipeline registers (539 bits).
- The register file and data memory are built from LUT RAM in both designs.
- The instruction memory is a ROM loaded with the same test program, so the numbers depend slightly on that program.
- For synthesis, `riscv_top` needs an output port, or Vivado removes the whole design. I added `output wire [31:0] wb_out` (the write-back value) for these runs.

## Future work
 
- [ ] Branch prediction to reduce the 2-cycle branch penalty
- [ ] CSRs, traps and `ecall`
 
## References
 
- Harris and Harris, *Digital Design and Computer Architecture: RISC-V Edition*, Chapter 7
- Patterson and Hennessy, *Computer Organization and Design: RISC-V Edition*
- [riscv-tests](https://github.com/riscv-software-src/riscv-tests)
 
