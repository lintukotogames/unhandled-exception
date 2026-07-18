# Janzasm Language Reference

## Overview

Janzasm is an assembly-like language designed for a custom 16-bit virtual machine. This document describes its syntax, registers, instructions, operands, and bytecode structure.

---

## Syntax

- **Program Structure:**
  - A program consists of lines, each being a label, an instruction, or a blank line.
  - Comments start with `;` and continue to the end of the line.

- **Labels:**
  - Defined as `label_name:` at the start of a line.
  - Used as jump/call targets and data references.

- **Instructions:**
  - Each instruction may take zero, one, or two operands.
  - Operands can be registers, immediates, labels, or memory references.

---

## Registers

Janzasm provides two register banks:

### 16-bit General-Purpose Registers

| Register | Description |
|----------|-------------|
| `r0` | General-purpose 16-bit register |
| `r1` | General-purpose 16-bit register |
| `r2` | General-purpose 16-bit register |
| `r3` | General-purpose 16-bit register |
| `r4` | General-purpose 16-bit register |
| `r5` | General-purpose 16-bit register |
| `r6` | General-purpose 16-bit register |
| `r7` | General-purpose 16-bit register |

### 8-bit Subregisters

| Register | Relation | Description |
|----------|----------|-------------|
| `b0` | Low byte of `r0` | 8-bit access to lower byte of r0 |
| `b1` | Low byte of `r1` | 8-bit access to lower byte of r1 |
| `b2` | Low byte of `r2` | 8-bit access to lower byte of r2 |
| `b3` | Low byte of `r3` | 8-bit access to lower byte of r3 |
| `b4` | Low byte of `r4` | 8-bit access to lower byte of r4 |
| `b5` | Low byte of `r5` | 8-bit access to lower byte of r5 |
| `b6` | Low byte of `r6` | 8-bit access to lower byte of r6 |
| `b7` | Low byte of `r7` | 8-bit access to lower byte of r7 |

### Register Notes

- Each 8-bit register `bN` is the **low byte** of the corresponding 16-bit register `rN`.
- There is **no direct way** to access or modify the high byte of any 16-bit register.
- 8-bit operations on `bN` only affect the low byte of `rN`; 16-bit operations on `rN` affect both bytes.
- The program counter (`pc`) is CPU-internal and **cannot be read or written** by user programs.

---

## Operand Types

| Type | Syntax | Description |
|------|--------|-------------|
| Register | `r0`, `b3` | CPU register |
| Immediate | `42`, `0x2A`, `0b101010` | Decimal, hex, or binary constant |
| Indirect | `[r0]` | Memory at address in register |
| Label | `my_label` | Symbolic address |

---

## Instructions

### Control Flow & Special

#### `nop` — No Operation

Does nothing. Used for timing or padding.

```asm
nop
```

#### `hlt` — Halt

Stops program execution.

```asm
hlt
```

#### `ret` — Return

Returns from a subroutine. Pops the return address from the stack.

```asm
call my_sub
; ...
my_sub:
    ; do something
    ret
```

---

### Data Movement

#### `ld` — Load

Loads a value into a register.

**Syntax:** `ld <destination>, <source>`

- `destination`: 16-bit or 8-bit register, or indirect
- `source`: register, immediate, label, or indirect

**Examples:**

```asm
ld r0, 0x1234      ; Load immediate into r0
ld r1, r0          ; Copy r0 to r1
ld b0, 0x42        ; Load 8-bit value into b0
ld [r0], r1        ; Store r1 at memory address in r0
ld r2, my_label    ; Load address of label into r2
```

---

### Arithmetic

#### `add` — Add

Adds source to destination, stores result in destination.

**Syntax:** `add <destination>, <source>`

```asm
ld r0, 10
ld r1, 5
add r0, r1         ; r0 = r0 + r1 = 15
```

#### `sub` — Subtract

Subtracts source from destination, stores result in destination.

**Syntax:** `sub <destination>, <source>`

```asm
ld r0, 10
ld r1, 3
sub r0, r1         ; r0 = r0 - r1 = 7
```

#### `inc` — Increment

Increments register or memory by 1.

**Syntax:** `inc <register|[register]>`

```asm
ld r0, 5
inc r0             ; r0 = 6
inc [r1]           ; Increment memory at address in r1
```

#### `dec` — Decrement

Decrements register or memory by 1.

**Syntax:** `dec <register|[register]>`

```asm
ld r0, 5
dec r0             ; r0 = 4
dec [r1]           ; Decrement memory at address in r1
```

#### `cmp` — Compare

Compares two values and sets CPU flags (used by branch instructions).

**Syntax:** `cmp <operand1>, <operand2>`

```asm
ld r0, 10
ld r1, 10
cmp r0, r1         ; Sets flags: equal
beq values_equal   ; Branch if equal
```

---

### Bitwise Operations

#### `and` — Bitwise AND

**Syntax:** `and <destination>, <source>`

```asm
ld r0, 0b11110000
ld r1, 0b10101010
and r0, r1         ; r0 = 0b10100000
```

#### `or` — Bitwise OR

**Syntax:** `or <destination>, <source|immediate>`

```asm
ld r0, 0b11110000
or r0, 0b00001111  ; r0 = 0b11111111
```

#### `xor` — Bitwise XOR

**Syntax:** `xor <destination>, <source|immediate>`

```asm
ld r0, 0b11110000
xor r0, 0b10101010 ; r0 = 0b01011010
```

#### `not` — Bitwise NOT

Inverts all bits.

**Syntax:** `not <register|[register]>`

```asm
ld r0, 0b11110000
not r0             ; r0 = 0b0000111100001111 (16-bit inversion)
```

#### `shl` — Shift Left

Shifts bits left by 1.

**Syntax:** `shl <register>`

```asm
ld r0, 0b00000001
shl r0             ; r0 = 0b00000010
```

#### `shr` — Shift Right

Shifts bits right by 1.

**Syntax:** `shr <register>`

```asm
ld r0, 0b00000010
shr r0             ; r0 = 0b00000001
```

#### `rol` — Rotate Left

Rotates bits left by 1 (MSB wraps to LSB).

**Syntax:** `rol <register>`

```asm
ld r0, 0b10000000_00000000
rol r0             ; r0 = 0b00000000_00000001
```

#### `ror` — Rotate Right

Rotates bits right by 1 (LSB wraps to MSB).

**Syntax:** `ror <register>`

```asm
ld r0, 0b00000000_00000001
ror r0             ; r0 = 0b10000000_00000000
```

---

### Control Flow

#### `jmp` — Jump

Unconditional jump to address.

**Syntax:** `jmp <register|[register]|label|immediate>`

```asm
jmp my_label       ; Jump to label
jmp r0             ; Jump to address in r0
jmp [r0]           ; Jump to address stored at memory[r0]
jmp 0x1000         ; Jump to absolute address
```

#### `call` — Call Subroutine

Pushes return address and jumps to subroutine.

**Syntax:** `call <register|[register]|label|immediate>`

```asm
call my_subroutine
; continues here after ret

my_subroutine:
    ; do work
    ret
```

---

### Branch Instructions

Branch instructions use flags set by `cmp`.

#### `bz` — Branch if Zero

Branches if the tested value is zero.

**Syntax:** `bz [test], <target>`

```asm
ld r0, 0
bz r0, is_zero     ; Branch if r0 == 0
```

#### `bnz` — Branch if Not Zero

Branches if the tested value is not zero.

**Syntax:** `bnz [test], <target>`

```asm
ld r0, 5
bnz r0, not_zero   ; Branch if r0 != 0
```

#### `beq` — Branch if Equal

Branches if the last `cmp` result was equal.

**Syntax:** `beq <target>`

```asm
cmp r0, r1
beq values_match   ; Branch if r0 == r1
```

#### `bne` — Branch if Not Equal

Branches if the last `cmp` result was not equal.

**Syntax:** `bne <target>`

```asm
cmp r0, r1
bne values_differ  ; Branch if r0 != r1
```

#### `blt` — Branch if Less Than

Branches if operand1 < operand2 (from last `cmp`).

**Syntax:** `blt <target>`

```asm
cmp r0, r1
blt r0_smaller     ; Branch if r0 < r1
```

#### `bgt` — Branch if Greater Than

Branches if operand1 > operand2 (from last `cmp`).

**Syntax:** `bgt <target>`

```asm
cmp r0, r1
bgt r0_bigger      ; Branch if r0 > r1
```

#### `bge` — Branch if Greater or Equal

Branches if operand1 >= operand2 (from last `cmp`).

**Syntax:** `bge <target>`

```asm
cmp r0, r1
bge r0_ge_r1       ; Branch if r0 >= r1
```

#### `ble` — Branch if Less or Equal

Branches if operand1 <= operand2 (from last `cmp`).

**Syntax:** `ble <target>`

```asm
cmp r0, r1
ble r0_le_r1       ; Branch if r0 <= r1
```

---

### I/O Operations

#### `inp` — Input

Reads a byte from an I/O port into a register.

**Syntax:** `inp <destination>, <port>`

```asm
inp b0, b1         ; Read from port in b1 into b0
inp b0, [r0]       ; Read from port at address in r0
```

#### `inpz` — Input Until Zero

Reads bytes from an I/O port until zero, storing at memory address.

**Syntax:** `inpz <port>, <address>`

```asm
ld r0, 0x2000      ; Destination buffer
inpz b0, r0        ; Read from port b0 into buffer at r0
```

#### `outp` — Output

Writes a byte to an I/O port.

**Syntax:** `outp <source>, <port>`

```asm
ld b0, 0x41        ; ASCII 'A'
outp b0, b1        ; Output b0 to port in b1
outp [r0], b1      ; Output memory at r0 to port b1
```

#### `outpz` — Output Until Zero

Outputs bytes from memory until zero byte is encountered.

**Syntax:** `outpz <address>, <port>`

```asm
ld r0, my_string
outpz r0, b0       ; Output string at r0 to port b0

my_string:
    ds "Hello\x00"
```

---

## Directives

#### `.org` — Set Origin

Sets the address for the following code/data.

**Syntax:** `.org <address>`

```asm
.org 0x1000
start:
    nop            ; This instruction is at address 0x1000
```

#### `db` — Define Byte(s)

Defines one or more bytes of data.

**Syntax:** `db <byte>[, <byte>, ...]`

```asm
my_data:
    db 0x01, 0x02, 0x03
    db 255
```

#### `dw` — Define Word(s)

Defines one or more 16-bit words (little-endian).

**Syntax:** `dw <word>[, <word>, ...]`

```asm
my_words:
    dw 0x1234, 0x5678
```

#### `ds` — Define String

Defines a string of bytes.

**Syntax:** `ds "string"`

Escape sequences: `\n`, `\r`, `\t`, `\\`, `\"`, `\xHH`

```asm
greeting:
    ds "Hello, World!\n\x00"
```

---

## Bytecode Structure

- **Instruction Size:** 4 bytes (1 byte opcode + 3 bytes operands/padding)
- **Operand Header:** Upper 4 bits = type, lower 4 bits = register code

### Opcode Table

| Opcode | Hex | Category |
|--------|-----|----------|
| NOP | 0x00 | Control |
| LD | 0x01 | Data Movement |
| HLT | 0x02 | Control |
| RET | 0x03 | Control |
| ADD | 0x10 | Arithmetic |
| SUB | 0x11 | Arithmetic |
| INC | 0x12 | Arithmetic |
| DEC | 0x13 | Arithmetic |
| CMP | 0x14 | Arithmetic |
| AND | 0x20 | Bitwise |
| OR | 0x21 | Bitwise |
| XOR | 0x22 | Bitwise |
| NOT | 0x23 | Bitwise |
| SHL | 0x24 | Bitwise |
| SHR | 0x25 | Bitwise |
| ROL | 0x26 | Bitwise |
| ROR | 0x27 | Bitwise |
| JMP | 0x30 | Control Flow |
| CALL | 0x31 | Control Flow |
| BZ | 0x40 | Branch |
| BNZ | 0x41 | Branch |
| BEQ | 0x42 | Branch |
| BNE | 0x43 | Branch |
| BLT | 0x44 | Branch |
| BGT | 0x45 | Branch |
| BGE | 0x46 | Branch |
| BLE | 0x47 | Branch |
| INP | 0x50 | I/O |
| INPZ | 0x51 | I/O |
| OUTP | 0x52 | I/O |
| OUTPZ | 0x53 | I/O |

### Register Codes

| Code | 16-bit | 8-bit |
|------|--------|-------|
| 0x0 | r0 | — |
| 0x1 | r1 | — |
| 0x2 | r2 | — |
| 0x3 | r3 | — |
| 0x4 | r4 | — |
| 0x5 | r5 | — |
| 0x6 | r6 | — |
| 0x7 | r7 | — |
| 0x8 | — | b0 |
| 0x9 | — | b1 |
| 0xA | — | b2 |
| 0xB | — | b3 |
| 0xC | — | b4 |
| 0xD | — | b5 |
| 0xE | — | b6 |
| 0xF | — | b7 |

### Operand Types

| Type | Code | Description |
|------|------|-------------|
| Register | 0x0 | r0–r7, b0–b7 |
| Immediate8 | 0x1 | 8-bit value |
| Immediate16 | 0x2 | 16-bit value |
| IndirectRegister | 0x3 | [register] |
| LabelRef | 0x6 | Label address |

---

## Complete Example

```asm
; Hello World example
.org 0x1000

start:
    ld r0, message     ; Load address of message
    ld b1, 0x01        ; Console output port
    
print_loop:
    ld b0, [r0]        ; Load character
    bz b0, done        ; If zero, we're done
    outp b0, b1        ; Output character
    inc r0             ; Next character
    jmp print_loop
    
done:
    hlt

message:
    ds "Hello, World!\x00"
```

---

## Error Handling

- Unknown instructions cause compile-time errors.
- Register size mismatches (e.g., loading 16-bit value into 8-bit register) are not allowed.
- Undefined labels cause link-time errors.
- Indirect addressing requires 16-bit registers (`[r0]` valid, `[b0]` invalid).
