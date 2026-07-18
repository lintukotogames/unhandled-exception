# Devices

This document describes the I/O devices available in Janzasm.

## Overview

Devices implement the `IIODevice` interface and communicate with the VM through port-based I/O. Each device is assigned a range of ports starting at `PortStart` with `PortCount` ports available.

---

## ConsoleDevice

The Console Device provides text input and output capabilities for programs.

### Port Mapping

| Port | Address | Direction | Description |
|------|---------|-----------|-------------|
| 0    | 0x0A    | Read      | Read next character from input buffer (returns 0 if empty) |
| 0    | 0x0A    | Write     | Write ASCII character to console |
| 1    | 0x0B    | Read      | Get count of available input characters |
| 1    | 0x0B    | Write     | Special function control |

### Reading Input (Port 0)

Reading from port 0 dequeues and returns the next character from the input buffer. If the buffer is empty, returns `0`.

### Reading Input Count (Port 1)

Reading from port 1 returns the number of characters available in the input buffer. This also latches any pending input into the readable buffer.

### Writing Output (Port 0)

Writing to port 0 outputs the byte as an ASCII character to the console:

| Value | Behavior |
|-------|----------|
| 9     | Tab character |
| 10    | Newline |
| 13    | Newline (carriage return) |
| 32-126| Printable ASCII character |
| Other | Displays as `.` |

### Special Functions (Port 1)

Writing to port 1 triggers special console functions:

| Value | Function |
|-------|----------|
| 1     | Clear screen |

### Example Usage

```asm
; Print 'A' to console
MOV R0, 65      ; ASCII 'A'
OUT 10, R0      ; Write to console port

; Check if input available
IN R0, 11       ; Read input count
CMP R0, 0
JZ no_input

; Read input character
IN R0, 10       ; Read character from buffer

; Clear the screen
MOV R0, 1
OUT 11, R0      ; Send clear command
```

---

## DSKY (Display/Keyboard)

The DSKY is a hexadecimal keypad input device inspired by the Apollo Guidance Computer's interface. It provides a 16-key hexadecimal input pad plus control keys, and displays the entered input on a small screen.

### Overview

The DSKY does not use port-based I/O. Instead, it communicates through the Console Device's input buffer. When the user presses RET, the accumulated key codes are sent to the Console input buffer, making them available for the program to read.

### Key Layout

```
┌─────┬─────┬─────┬─────┬─────────┐
│  0  │  1  │  2  │  3  │   RET   │
├─────┼─────┼─────┼─────┼─────────┤
│  4  │  5  │  6  │  7  │   DEL   │
├─────┼─────┼─────┼─────┼─────────┤
│  8  │  9  │  A  │  B  │   ESC   │
├─────┼─────┼─────┼─────┼─────────┤
│  C  │  D  │  E  │  F  │  FUNCT  │
└─────┴─────┴─────┴─────┴─────────┘
```

### Key Codes

#### Hexadecimal Keys (0-F)

| Key | Code | Display |
|-----|------|---------|
| 0   | 0x10 | 0       |
| 1   | 0x11 | 1       |
| 2   | 0x12 | 2       |
| 3   | 0x13 | 3       |
| 4   | 0x20 | 4       |
| 5   | 0x21 | 5       |
| 6   | 0x22 | 6       |
| 7   | 0x23 | 7       |
| 8   | 0x30 | 8       |
| 9   | 0x31 | 9       |
| A   | 0x32 | A       |
| B   | 0x33 | B       |
| C   | 0x40 | C       |
| D   | 0x41 | D       |
| E   | 0x42 | E       |
| F   | 0x43 | F       |

#### Control Keys

| Key   | Code | Display | Description |
|-------|------|---------|-------------|
| RET   | 0x50 | <       | Submit input - sends all buffered key codes to Console, followed by 0x00 terminator |
| DEL   | 0x51 | *       | Delete last entered key (local only, not sent to Console) |
| ESC   | 0x52 | @       | Escape |
| FUNCT | 0x53 | #       | Function key |

### Input Behavior

1. **Accumulation**: As keys are pressed, their codes accumulate in an internal buffer (max 10 keys)
2. **Display**: The DSKY display shows the entered characters
3. **Deletion**: DEL removes the last character from the buffer and display
4. **Submission**: RET clears the Console input buffer, sends all accumulated key codes followed by `0x00`, then clears the DSKY display

### Reading DSKY Input

Since DSKY input is delivered through the Console Device, programs read it using Console ports:

```asm
; Wait for DSKY input
wait_input:
    IN R0, 11           ; Check Console input count
    CMP R0, 0
    JZ wait_input       ; Loop until input available

; Read key codes until terminator (0x00)
read_loop:
    IN R0, 10           ; Read next key code
    CMP R0, 0           ; Check for terminator
    JZ done             ; Exit if terminator
    ; Process key code in R0...
    JMP read_loop

done:
    ; Input complete
```
