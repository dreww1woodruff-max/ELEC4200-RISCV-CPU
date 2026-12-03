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
