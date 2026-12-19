# 5-Stage Pipelined RV32I RISC-V Processor
 
A 5-stage pipelined RISC-V processor written in Verilog. It supports all 37 RV32I base instructions and handles data and control hazards with forwarding, load-use stalls and branch/jump flushing.
 
This is the pipelined version of my [single-cycle RV32I processor](https://github.com/PranaySaha-hub/RV32I-Single-Cycle-Processor).
 
## Pipeline Datapath
 ![image alt](https://github.com/PranaySaha-hub/5-Stage-Pipelined-RV32I-RISCV-processor/blob/4858bc7aeff81800394b82ce8412888429095b52/pipeline_datapath.png)

## Pipeline
| Stage | What happens | Modules |
| --- | --- | --- |
| IF | Fetch the instruction at PC, compute PC + 4 | `PC.v`, `instrmem.v` |
| ID | Split the instruction, read registers, build the immediate, generate control signals | `IFIDreg.v`, `control.v`, `immediategen.v`, `registerfile.v` |
| EX | Forwarding, ALU, branch compare, PC + imm, branch/jump decision | `IDEXreg.v`, `forwarding_unit.v`, `ALUsrc.v`, `alu.v` |
| MEM | Load or store (byte, half-word, word) | `EXMEMreg.v`, `datamem.v` |
| WB | Pick the value written to rd: ALU result, load data, PC + 4 or PC + imm | `MEMWBreg.v`, `WBsel.v` |
 
The control unit decodes each instruction once in ID. Its signals travel down the pipeline registers with the instruction, along with the instruction's own PC + 4 and PC + imm.
 
## Hazard handling
 
| Hazard | Solution | Cost | Without it |
| --- | --- | --- | --- |
| Result needed by the next 1 or 2 instructions | Forwarding from MEM and WB into the ALU inputs (`forwarding_unit.v`) | 0 cycles | Stall until the value is written back: 2 cycles (next instruction), 1 cycle (2 instructions later) |
| Register read in the same cycle it is written | Register file writes on the falling clock edge | 0 cycles | 1 stall cycle |
| Load followed by an instruction that uses its result (except as store data) | Stall IF and ID for one cycle and insert a bubble (`stalling_unit.v`) | 1 cycle | Wrong result: the old register value is used |
| Load followed by a store of the loaded value | Forward the loaded value from WB to the data memory write input in MEM | 0 cycles | 1 stall cycle |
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
 
`tb/tb_riscv_top.v` is a self-checking testbench with two parts:
 
- **Directed test:** one program that hits every hazard: forwarding from MEM and WB, a load-use stall, a taken branch, `jal` and `jalr` flushes, and `auipc`. It checks the result registers, including that no wrong-path instruction wrote a register.
- **Random tests:** 5 programs of 200 random ALU, load and store instructions. They use only x1–x7, so most instructions depend on recent results and create many hazards. Each program is also run on a reference model inside the testbench, and all registers and data memory are compared.
 
It prints PASS or FAIL for each check and a final summary.
 
## Run it
 
Needs [Icarus Verilog](https://bleyer.org/icarus/). From the repository folder:
 
```bash
iverilog -g2012 -I rtl -o sim rtl/*.v tb/tb_riscv_top.v
vvp sim              # add +seed=<number> for different random programs
```
 
## Future work
 
- [ ] FPGA synthesis: Fmax, LUTs and flip-flops, compared with the single-cycle version
- [ ] Branch prediction to reduce the 2-cycle branch penalty
- [ ] CSRs, traps and `ecall`
 
## References
 
- Harris and Harris, *Digital Design and Computer Architecture: RISC-V Edition*, Chapter 7
- Patterson and Hennessy, *Computer Organization and Design: RISC-V Edition*
 
