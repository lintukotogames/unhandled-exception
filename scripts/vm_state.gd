class_name VMState
extends Node

signal memory_changed()

const MAX_8BIT_VALUE = 0xFF
const MAX_16BIT_VALUE = 0xFFFF
const MAX_MEMORY_SIZE = 65536  # 64 kbyte

var _pc : int;
var _i : int;

# 16-bit registers r0-r7 (b0-b7 are the low bytes of these)
var _r0 : int
var _r1 : int
var _r2 : int
var _r3 : int
var _r4 : int
var _r5 : int
var _r6 : int
var _r7 : int

var _memory : PackedByteArray = PackedByteArray()
var _memory_repr: PackedStringArray
var _label :  Dictionary = {}
var _stack : Array[int] = []

var _flags : CPUEnums.Flags = CPUEnums.Flags.NONE

var program_compiled: bool = false

@export var io_bus : IOBus

var PC : int:
    get:
        return _pc
    set(value):
        _pc = value

var I : int:
    get:
        return _i
    set(value):
        _i = value


# 16-bit registers r0-r7
var R0 : int:
    get:
        return _r0
    set(value):
        _r0 = value

var R1 : int:
    get:
        return _r1
    set(value):
        _r1 = value

var R2 : int:
    get:
        return _r2
    set(value):
        _r2 = value

var R3 : int:
    get:
        return _r3
    set(value):
        _r3 = value

var R4 : int:
    get:
        return _r4
    set(value):
        _r4 = value

var R5 : int:
    get:
        return _r5
    set(value):
        _r5 = value

var R6 : int:
    get:
        return _r6
    set(value):
        _r6 = value

var R7 : int:
    get:
        return _r7
    set(value):
        _r7 = value

# 8-bit registers b0-b7 are aliases for the low bytes of r0-r7
var B0 : int:
    get:
        return _r0 & 0xFF
    set(value):
        _r0 = (_r0 & 0xFF00) | (value & 0xFF)

var B1 : int:
    get:
        return _r1 & 0xFF
    set(value):
        _r1 = (_r1 & 0xFF00) | (value & 0xFF)

var B2 : int:
    get:
        return _r2 & 0xFF
    set(value):
        _r2 = (_r2 & 0xFF00) | (value & 0xFF)

var B3 : int:
    get:
        return _r3 & 0xFF
    set(value):
        _r3 = (_r3 & 0xFF00) | (value & 0xFF)

var B4 : int:
    get:
        return _r4 & 0xFF
    set(value):
        _r4 = (_r4 & 0xFF00) | (value & 0xFF)

var B5 : int:
    get:
        return _r5 & 0xFF
    set(value):
        _r5 = (_r5 & 0xFF00) | (value & 0xFF)

var B6 : int:
    get:
        return _r6 & 0xFF
    set(value):
        _r6 = (_r6 & 0xFF00) | (value & 0xFF)

var B7 : int:
    get:
        return _r7 & 0xFF
    set(value):
        _r7 = (_r7 & 0xFF00) | (value & 0xFF)

var FlagZ : bool:
    get:
        return (_flags & CPUEnums.Flags.ZERO) != 0
    set(value):
        set_flag(CPUEnums.Flags.ZERO, value)

var FlagC : bool:
    get:
        return (_flags & CPUEnums.Flags.CARRY) != 0
    set(value):
        set_flag(CPUEnums.Flags.CARRY, value)

var FlagO : bool:
    get:
        return (_flags & CPUEnums.Flags.OVERFLOW) != 0
    set(value):
        set_flag(CPUEnums.Flags.OVERFLOW, value)

var FlagN : bool:
    get:
        return (_flags & CPUEnums.Flags.NEGATIVE) != 0
    set(value):
        set_flag(CPUEnums.Flags.NEGATIVE, value)

var Flags : CPUEnums.Flags:
    get:
        return _flags
    set(value):
        _flags = value


func _ready() -> void:
    reset()


func set_flag(flag: CPUEnums.Flags, is_set: bool) -> void:
    if is_set:
        _flags = (_flags | flag) as CPUEnums.Flags  # Set flag using bitwise OR
    else:
        _flags = (_flags & ~flag) as CPUEnums.Flags  # Clear flag using bitwise AND with complement 


func get_register(register: String) -> int:
    match register:
        # 16-bit registers r0-r7
        "r0":
            return _r0
        "r1":
            return _r1
        "r2":
            return _r2
        "r3":
            return _r3
        "r4":
            return _r4
        "r5":
            return _r5
        "r6":
            return _r6
        "r7":
            return _r7
        # 8-bit registers b0-b7 (low bytes of r0-r7)
        "b0":
            return B0
        "b1":
            return B1
        "b2":
            return B2
        "b3":
            return B3
        "b4":
            return B4
        "b5":
            return B5
        "b6":
            return B6
        "b7":
            return B7
        # Special registers
        "i":
            return _i
        "pc":
            return _pc
        _:
            push_error("Unknown register: %s" % name)
            return 0


func set_register(register: String, value: int) -> void:
    match register:
        # 16-bit registers r0-r7
        "r0":
            R0 = value
        "r1":
            R1 = value
        "r2":
            R2 = value
        "r3":
            R3 = value
        "r4":
            R4 = value
        "r5":
            R5 = value
        "r6":
            R6 = value
        "r7":
            R7 = value
        # 8-bit registers b0-b7
        "b0":
            B0 = value
        "b1":
            B1 = value
        "b2":
            B2 = value
        "b3":
            B3 = value
        "b4":
            B4 = value
        "b5":
            B5 = value
        "b6":
            B6 = value
        "b7":
            B7 = value
        # Special registers
        "i":
            I = value
        "pc":
            PC = value
        _:
            push_error("Unknown register: %s" % name)


func read_memory(address: int) -> int:
    return _memory[address]


func write_memory(address: int, value: int) -> void: 
    if value < 0 or value > 255:
        push_error("Memory write must be 8-bit (0–255)")
    _memory[address] = value

    update_memory_repr(address)
    memory_changed.emit()


func write_memory_block(startAddress: int, data: Array) -> void:
    if (startAddress + data.size()) > _memory.size():
        push_error("Memory block would exceed bounds (address 0x{(startAddress + data.size()):X4})" % startAddress)
    
    for i in range(data.size()):
        _memory[startAddress + i] = data[i];
        update_memory_repr(startAddress + i)

    memory_changed.emit()
        

func update_memory_repr(address: int) -> void:
    @warning_ignore("integer_division")
    var lineIndex: int = address / 8
    var lineStartAddress: int = lineIndex * 8
    var lineBytes: Array[String] = []
    var asciiRepr: String = ""
    
    for i in range(8):
        var byteValue = _memory[lineStartAddress + i]
        lineBytes.append("%02X" % byteValue)
        asciiRepr += char(byteValue) if (byteValue >= 32 and byteValue <= 126) else "."
    
    _memory_repr[lineIndex] = "0x%04X\t%s\t%s" % [lineStartAddress, " ".join(lineBytes), asciiRepr]


func read_memory_block(startAddress: int, length: int) -> Array:
    if (startAddress + length > _memory.size()):
        push_error("Memory block would exceed bounds (address 0x{(startAddress + length):X4})" % startAddress)
    
    var result = Array()
    
    for i in range(length):
        result.append(_memory[startAddress + i])
    return result


func resolve_label(label: String) -> int:
    var address = _label.get(label, null)
    if not address:
        push_error("Label '%s' not defined." % label)
    return address


func define_label(label: String, address: int) -> void:
    if _label.has(label):
        push_error("Label '%s' is already defined." % label)
    _label[label] = address


func push_stack(value: int) -> void:
    _stack.append(value);


func pop_stack() -> int:
    if _stack.size() == 0:
        push_error("Stack underflow: no return address to pop.")
        return 0
    return _stack.pop_back()


func get_flags_string() -> String:
    var z = "Z" if FlagZ else "-";
    var c = "C" if FlagC else "-";
    var o = "O" if FlagO else "-";
    var n = "N" if FlagN else "-";
    return "%s%s%s%s" % [z, c, o, n];


func reset() -> void:
    _pc = 0;
    _i = 0;
    # 16-bit registers (b0-b7 are low bytes of these, so no separate reset needed)
    _r0 = 0;
    _r1 = 0;
    _r2 = 0;
    _r3 = 0;
    _r4 = 0;
    _r5 = 0;
    _r6 = 0;
    _r7 = 0;
    _flags = CPUEnums.Flags.NONE;
    _memory.resize(MAX_MEMORY_SIZE);
    _memory.fill(0);  # Clear memory to zero

    # Initialize memory representation
    _memory_repr = PackedStringArray()
    for i in range(0, MAX_MEMORY_SIZE, 8):
        _memory_repr.append("0x%04X\t00 00 00 00 00 00 00 00\t........" % i)
    
    _label.clear();
    _stack.clear();

    program_compiled = false


func reset_cpu() -> void:
    _pc = 0;
    _i = 0;
    # 16-bit registers (b0-b7 are low bytes of these, so no separate reset needed)
    _r0 = 0;
    _r1 = 0;
    _r2 = 0;
    _r3 = 0;
    _r4 = 0;
    _r5 = 0;
    _r6 = 0;
    _r7 = 0;
    _flags = CPUEnums.Flags.NONE;
    _stack.clear();
    # Note: Memory and labels are preserved
