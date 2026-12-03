# Interface Contract

Signal encodings and module ports for the modules written so far. If an encoding changes, change it here first, then in every module and testbench that uses it.

## Repo layout

- `rtl/` design files (synthesizable)
- `tb/` testbenches (simulation only)
- `sim/` compiled simulation output (not committed)
- `docs/` documentation, including `isa.md` (instruction table)

Compile and run a testbench from the project root:

```
iverilog -o sim/<name>_tb rtl/<module>.v tb/<name>_tb.v
vvp sim/<name>_tb
```

`imem_tb` loads `tb/imem_test.hex`, so run `vvp` from the project root for the path to resolve.

## ALUOp (ALU control input)

2 bits. It tells the ALU control block whether the opcode alone decides the ALU operation, or the function fields must be decoded.

| ALUOp | Name | Meaning |
|---|---|---|
| `00` | OP_ADD | Force ADD |
| `01` | OP_SUB | Force SUB |
| `10` | OP_RTYPE | R-type: decode `{funct7_b5, funct3}` |
| `11` | OP_ITYPE | I-type arithmetic: decode `{1'b0, funct3}` (bit 30 is an immediate bit here, so it is forced to 0) |

### Instruction to ALUOp

| Instruction | ALUOp |
|---|---|
| ADD, SUB, AND, OR, XOR, SLT | `10` |
| ADDI, ANDI, ORI | `11` |
| LW, SW, JAL, JALR | `00` |
| BEQ, BNE | `01` |

BEQ and BNE subtract rs1 - rs2 and use the ALU `zero` flag. The control unit takes the branch when `zero` is 1 for BEQ, or when `zero` is 0 for BNE.

## alu_ctrl (ALU control output, ALU input)

4 bits. For R-type and I-type the code is `{funct7_b5, funct3}`, so each code matches the instruction's own function fields.

| Operation | alu_ctrl |
|---|---|
| ADD | `4'b0000` |
| SUB | `4'b1000` |
| AND | `4'b0111` |
| OR | `4'b0110` |
| XOR | `4'b0100` |
| SLT | `4'b0010` |

Any other code makes the ALU output 0.

## imm_sel (immediate generator select)

2 bits. Picks which instruction format `immgen` decodes. There is no U-type (no LUI), so 2 bits are enough.

| imm_sel | Name | Format |
|---|---|---|
| `00` | IMM_I | I-type: `instr[31:20]` |
| `01` | IMM_S | S-type: `{instr[31:25], instr[11:7]}` |
| `10` | IMM_B | B-type: `{instr[31], instr[7], instr[30:25], instr[11:8], 1'b0}` |
| `11` | IMM_J | J-type: `{instr[31], instr[19:12], instr[20], instr[30:21], 1'b0}` |

### Instruction to imm_sel

| Instruction | imm_sel |
|---|---|
| ADDI, ANDI, ORI, LW, JALR | `00` |
| SW | `01` |
| BEQ, BNE | `10` |
| JAL | `11` |

R-type instructions have no immediate, so their `imm_sel` is a don't-care.

## pc_sel (next-PC select)

2 bits. Picks where the PC goes at the next rising edge. The control unit generates it from the opcode and the ALU `zero` flag, so the branch decision is made outside the `pc` module.

| pc_sel | Name | Next PC |
|---|---|---|
| `00` | PC_PLUS4 | `pc + 4` |
| `01` | PC_REL | `pc + imm` (taken BEQ/BNE, JAL) |
| `10` | PC_JALR | `(rs1_data + imm) & ~1` |
| `11` | unused | falls back to `pc + 4` |

### Instruction to pc_sel

| Instruction | pc_sel |
|---|---|
| All non-control-flow instructions, and BEQ/BNE not taken | `00` |
| BEQ when `zero` = 1, BNE when `zero` = 0, JAL | `01` |
| JALR | `10` |

## Module ports

### `alu` (`rtl/alu.v`)

| Port | Dir | Width | Description |
|---|---|---|---|
| `a` | in | 32 | rs1 value |
| `b` | in | 32 | rs2 value or immediate |
| `alu_ctrl` | in | 4 | Operation select (table above) |
| `result` | out | 32 | Operation result |
| `zero` | out | 1 | 1 when `result` is all zeros |

SLT is a signed compare.

### `alu_control` (`rtl/alu_control.v`)

| Port | Dir | Width | Description |
|---|---|---|---|
| `ALUOp` | in | 2 | ALU operation category (table above) |
| `funct3` | in | 3 | Instruction bits 14:12 |
| `funct7_b5` | in | 1 | Instruction bit 30 |
| `alu_ctrl` | out | 4 | To the ALU |

Combinational. When `ALUOp` is `00` or `01` the function fields are ignored.

### `immgen` (`rtl/immgen.v`)

| Port | Dir | Width | Description |
|---|---|---|---|
| `instr` | in | 32 | Full instruction word |
| `imm_sel` | in | 2 | Immediate format select (table above) |
| `imm` | out | 32 | Sign-extended immediate |

Combinational. Every immediate is sign-extended from `instr[31]`. The B-type and J-type immediates already include the implicit 0 in bit 0, so the PC adder uses `imm` directly with no extra shift. Ranges: I and S are -2048 to +2047, B is -4096 to +4094, J is -1048576 to +1048574 (B and J are even offsets only).

### `regfile` (`rtl/regfile.v`)

| Port | Dir | Width | Description |
|---|---|---|---|
| `clk` | in | 1 | Clock, writes happen on the rising edge |
| `write_enable` | in | 1 | 1 = write `rd_data` into `rd_addr` at the next rising edge |
| `rs1_addr` | in | 5 | Source register 1 select |
| `rs2_addr` | in | 5 | Source register 2 select |
| `rd_addr` | in | 5 | Destination register select |
| `rd_data` | in | 32 | Value to write |
| `rs1_data` | out | 32 | Value of register `rs1_addr` |
| `rs2_data` | out | 32 | Value of register `rs2_addr` |

32 x 32-bit registers. Reads are combinational and there is no write-to-read forwarding, so a read in the same cycle as a write returns the old value. Writes are synchronous. x0 always reads as 0 and writes to it are ignored. Registers are not reset, so unwritten registers read as X in simulation.

### `dmem` (`rtl/dmem.v`)

| Port | Dir | Width | Description |
|---|---|---|---|
| `clk` | in | 1 | Clock, writes happen on the rising edge |
| `mem_write` | in | 1 | 1 = write `write_data` into the word at `addr` at the next rising edge |
| `addr` | in | 32 | Byte address (word aligned), from the ALU result |
| `write_data` | in | 32 | rs2 value for SW |
| `read_data` | out | 32 | Word at `addr`, for LW |

Parameter `DEPTH` is the number of 32-bit words (default 256, so valid byte addresses are `0x000` to `0x3FC`). Only word accesses (LW/SW) are supported, so `addr[1:0]` is ignored. Reads are combinational and there is no write-to-read forwarding, so a read in the same cycle as a write returns the old value. Writes are synchronous. Memory is zeroed at time 0, so unwritten words read 0 (unlike `regfile`, which reads X).

### `imem` (`rtl/imem.v`)

| Port | Dir | Width | Description |
|---|---|---|---|
| `addr` | in | 32 | Byte address (word aligned), from the PC |
| `instr` | out | 32 | Instruction word at `addr` |

Parameter `DEPTH` is the number of 32-bit words (default 256, must be a power of 2, so valid byte addresses are `0x000` to `0x3FC`). Parameter `INIT_FILE` is an optional hex file loaded with `$readmemh` (one 32-bit word per line, `@addr` sets the start word). Read-only with a combinational read and no clock. `addr[1:0]` is ignored and addresses past the end wrap. Words not set by `INIT_FILE` read as NOP (`0x00000013`, `addi x0, x0, 0`), unlike `dmem`, which reads 0.

### `pc` (`rtl/pc.v`)

| Port | Dir | Width | Description |
|---|---|---|---|
| `clk` | in | 1 | Clock, PC updates on the rising edge |
| `reset` | in | 1 | Synchronous, active high, PC becomes 0 |
| `pc_sel` | in | 2 | Next-PC select (table above) |
| `imm` | in | 32 | From `immgen` (B or J type, or I type for JALR) |
| `rs1_data` | in | 32 | From `regfile`, used by JALR |
| `pc` | out | 32 | Current instruction byte address, to `imem` |
| `pc_plus4` | out | 32 | `pc + 4`, the link value written to `rd` by JAL and JALR |

The PC register is the only state in this module. The next-PC mux is combinational, and `pc_plus4` updates whenever `pc` does. `reset` overrides `pc_sel`. The PC is not initialized, so it reads X until the first rising edge with `reset` high. The top level must pulse `reset` before the first fetch. JALR clears bit 0 of the target only, it does not force word alignment (`imem` ignores `addr[1:0]`).
