class_name CPUEnums
extends Object


enum OPCcodes {
    ADD = 0x10,
    AND = 0x20,
    BEQ = 0x42,
    BNE = 0x43,
    BGT = 0x45,
    BGE = 0x46,
    BLE = 0x47,
    BLT = 0x44,
    BNZ = 0x41,
    BZ = 0x40,
    CALL = 0x31,
    CMP = 0x14,
    DEC = 0x13,
    HLT = 0x02,
    INC = 0x12,
    INP = 0x50,
    INPZ = 0x51,
    JMP = 0x30,
    LD = 0x01,
    NOP = 0x00,
    NOT = 0x23,
    OR = 0x21,
    OUTP = 0x52,
    OUTPZ = 0x53,
    RET = 0x03,
    ROL = 0x26,
    ROR = 0x27,
    SHL = 0x24,
    SHR = 0x25,
    SUB = 0x11,
    XOR = 0x22
}


enum Flags {
    NONE = 0,
    CARRY = 1 << 0,  # Bit 0
    ZERO = 1 << 1,   # Bit 1
    NEGATIVE = 1 << 2, # Bit 2
    OVERFLOW = 1 << 3 # Bit 3
}


enum Operands {
    REG16 = 0x00,
    REG8 = 0x01,
    IMMEDIATE_8 = 0x02,
    IMMEDIATE_16 = 0x03,
    INDIRECT_REG = 0x04,
    INDIRECT_IMM_8 = 0x05,
    INDIRECT_IMM_16 = 0x06,
}
