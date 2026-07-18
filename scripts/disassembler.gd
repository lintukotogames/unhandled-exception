class_name Disassembler
extends Node

signal disassembly_changed()

@export var console: RichTextLabel

@export var vmstate: VMState
@export var offset: int = 0


var disassembly: Dictionary = {}


func disassemble_instruction() -> String:
	var start_offset: int = offset
	var opcode: int = read_byte()
	var b1: int = read_byte()
	var b2: int = read_byte()
	var b3: int = read_byte()

	var operand: String = ""
	var instruction: String = "Unknown instruction"

	match opcode:
		# Zero operand instructions
		BytecodeVM.OP_NOP:
			instruction = "nop"
		BytecodeVM.OP_RET:
			instruction = "ret"
		BytecodeVM.OP_HLT:
			instruction = "hlt"

		# Single operand instructions
		BytecodeVM.OP_INC:
			operand = format_single_operand(b1, b2, b3)
			instruction = "inc %s" % operand
		BytecodeVM.OP_DEC:
			operand = format_single_operand(b1, b2, b3)
			instruction = "dec %s" % operand
		BytecodeVM.OP_JMP:
			operand = format_single_operand(b1, b2, b3)
			instruction = "jmp %s" % operand
		BytecodeVM.OP_CALL:
			operand = format_single_operand(b1, b2, b3)
			instruction = "call %s" % operand
		BytecodeVM.OP_NOT:
			operand = format_single_operand(b1, b2, b3)
			instruction = "not %s" % operand
		BytecodeVM.OP_SHL:
			operand = format_single_operand(b1, b2, b3)
			instruction = "shl %s" % operand
		BytecodeVM.OP_SHR:
			operand = format_single_operand(b1, b2, b3)
			instruction = "shr %s" % operand
		BytecodeVM.OP_ROL:
			operand = format_single_operand(b1, b2, b3)
			instruction = "rol %s" % operand
		BytecodeVM.OP_ROR:
			operand = format_single_operand(b1, b2, b3)
			instruction = "ror %s" % operand

		# Branch instructions (single operand)
		BytecodeVM.OP_BEQ:
			operand = format_single_operand(b1, b2, b3)
			instruction = "beq %s" % operand
		BytecodeVM.OP_BNE:
			operand = format_single_operand(b1, b2, b3)
			instruction = "bne %s" % operand
		BytecodeVM.OP_BLT:
			operand = format_single_operand(b1, b2, b3)
			instruction = "blt %s" % operand
		BytecodeVM.OP_BGT:
			operand = format_single_operand(b1, b2, b3)
			instruction = "bgt %s" % operand
		BytecodeVM.OP_BGE:
			operand = format_single_operand(b1, b2, b3)
			instruction = "bge %s" % operand
		BytecodeVM.OP_BLE:
			operand = format_single_operand(b1, b2, b3)
			instruction = "ble %s" % operand

		# Two operand instructions
		BytecodeVM.OP_LD:
			instruction = format_two_operand_instruction(opcode, "ld", b1, b2, b3)
		BytecodeVM.OP_ADD:
			instruction = format_two_operand_instruction(opcode, "add", b1, b2, b3)
		BytecodeVM.OP_SUB:
			instruction = format_two_operand_instruction(opcode, "sub", b1, b2, b3)
		BytecodeVM.OP_CMP:
			instruction = format_two_operand_instruction(opcode, "cmp", b1, b2, b3)
		BytecodeVM.OP_AND:
			instruction = format_two_operand_instruction(opcode, "and", b1, b2, b3)
		BytecodeVM.OP_OR:
			instruction = format_two_operand_instruction(opcode, "or", b1, b2, b3)
		BytecodeVM.OP_XOR:
			instruction = format_two_operand_instruction(opcode, "xor", b1, b2, b3)

		# Branch instructions with test
		BytecodeVM.OP_BZ:
			instruction = format_two_operand_instruction(opcode, "bz", b1, b2, b3)
		BytecodeVM.OP_BNZ:
			instruction = format_two_operand_instruction(opcode, "bnz", b1, b2, b3)

		# I/O instructions (compatch two-operand format)
		BytecodeVM.OP_INP:
			instruction = format_two_operand_instruction(opcode, "inp", b1, b2, b3)
		BytecodeVM.OP_INPZ:
			instruction = format_two_operand_instruction(opcode, "inpz", b1, b2, b3)
		BytecodeVM.OP_OUTP:
			instruction = format_two_operand_instruction(opcode, "outp", b1, b2, b3)
		BytecodeVM.OP_OUTPZ:
			instruction = format_two_operand_instruction(opcode, "outpz", b1, b2, b3)

	return "%04X: %s" % [start_offset, instruction]


func read_byte() -> int:
	if offset >= vmstate.MAX_MEMORY_SIZE:
		push_error("Offset out of bounds")
		return 0
	
	var byte = vmstate._memory[offset]
	offset += 1
	return byte


func format_single_operand(b1: int, b2: int, b3: int) -> String:
	return format_operand_from_header(b1, (b3 << 8) | b2)


func format_two_operand_instruction(opcode: int, mnemonic: String, b1: int, b2: int, b3: int) -> String:

	var mode := two_operand_immediate_mode(opcode)
	var looks_like_second_header := is_decodable_header_only_operand(b2) and b3 == 0

	if mode == "none" or looks_like_second_header:
		var left := format_header_only_operand(b1)
		var right := format_header_only_operand(b2)
		return "%s %s, %s" % [mnemonic, left, right]

	var header_operand := format_header_only_operand(b1)
	var immediate_operand := format_two_operand_immediate(opcode, mode, b1, b2, b3)

	if mode == "first":
		return "%s %s, %s" % [mnemonic, immediate_operand, header_operand]

	return "%s %s, %s" % [mnemonic, header_operand, immediate_operand]


func format_two_operand_immediate(opcode: int, mode: String, first_header: int, lo: int, hi: int) -> String:
	var value := ((hi & 0xFF) << 8) | (lo & 0xFF)

	# ld immediate width follows destination width: reg8/indirect writes use byte immediates.
	if opcode == BytecodeVM.OP_LD and mode == "first":
		if header_uses_byte_width(first_header):
			return "0x%02X" % (value & 0xFF)

	return "0x%04X" % value


func header_uses_byte_width(header: int) -> bool:
	var type_code := (header >> 4) & 0x0F
	return type_code == CPUEnums.Operands.REG8 or type_code == CPUEnums.Operands.INDIRECT_REG


func format_operand_from_header(header: int, payload_value: int) -> String:
	var type_code: int = (header >> 4) & 0x0F
	var register_code: int = header & 0x0F

	match type_code:
		CPUEnums.Operands.REG16:
			if register_code <= 0x07:
				return register_name(register_code)
			return "??"
		CPUEnums.Operands.REG8:
			if register_code >= 0x08 and register_code <= 0x0F:
				return register_name(register_code)
			return "??"
		CPUEnums.Operands.INDIRECT_REG:
			return "[%s]" % register_name(register_code)
		CPUEnums.Operands.INDIRECT_IMM_8:
			return "[0x%02X]" % payload_value
		CPUEnums.Operands.INDIRECT_IMM_16:
			return "[0x%04X]" % payload_value
		CPUEnums.Operands.IMMEDIATE_8:
			return "0x%02X" % payload_value
		CPUEnums.Operands.IMMEDIATE_16:
			return "0x%04X" % payload_value

	return "??"


func format_header_only_operand(header: int) -> String:
	var type_code: int = (header >> 4) & 0x0F
	var register_code: int = header & 0x0F

	match type_code:
		CPUEnums.Operands.REG16:
			if register_code <= 0x07:
				return register_name(register_code)
		CPUEnums.Operands.REG8:
			if register_code >= 0x08 and register_code <= 0x0F:
				return register_name(register_code)
		CPUEnums.Operands.INDIRECT_REG:
			return "[%s]" % register_name(register_code)

	return "??"


func is_decodable_header_only_operand(header: int) -> bool:
	return format_header_only_operand(header) != "??"


func is_valid_header_byte(value: int) -> bool:
	var type_code := (value >> 4) & 0x0F
	return type_code == CPUEnums.Operands.REG16 \
		or type_code == CPUEnums.Operands.REG8 \
		or type_code == CPUEnums.Operands.INDIRECT_REG


func two_operand_immediate_mode(opcode: int) -> String:
	match opcode:
		BytecodeVM.OP_LD, BytecodeVM.OP_OR, BytecodeVM.OP_XOR:
			return "first"
		BytecodeVM.OP_BZ, BytecodeVM.OP_BNZ:
			return "second"
		_:
			return "none"


func register_name(id: int) -> String:
	match id:
		0x00:
			return "r0"
		0x01:
			return "r1"
		0x02:
			return "r2"
		0x03:
			return "r3"
		0x04:
			return "r4"
		0x05:
			return "r5"
		0x06:
			return "r6"
		0x07:
			return "r7"
		
		0x08:
			return "b0"
		0x09:
			return "b1"
		0x0A:
			return "b2"
		0x0B:
			return "b3"
		0x0C:
			return "b4"
		0x0D:
			return "b5"
		0x0E:
			return "b6"
		0x0F:
			return "b7"
	return "??"


func disassemble_program(start_offset: int) -> String:
	disassembly.clear()

	# Calculate first byte
	var first_byte: int = start_offset % 4  # four byte alignment
	offset = first_byte

	while offset < CPU.MAX_MEMORY:
		var instruction_str: String = disassemble_instruction()
		disassembly[offset] = instruction_str

	return "\n".join(disassembly.values())


func has_jumped(next_offset: int) -> void:
	if next_offset not in disassembly:
		emit_signal("disassembly_changed")
