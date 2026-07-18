class_name BytecodeVM
extends Node


const OP_ADD := CPUEnums.OPCcodes.ADD
const OP_AND := CPUEnums.OPCcodes.AND
const OP_BEQ := CPUEnums.OPCcodes.BEQ
const OP_BGE := CPUEnums.OPCcodes.BGE
const OP_BGT := CPUEnums.OPCcodes.BGT
const OP_BLE := CPUEnums.OPCcodes.BLE
const OP_BLT := CPUEnums.OPCcodes.BLT
const OP_BNE := CPUEnums.OPCcodes.BNE
const OP_BNZ := CPUEnums.OPCcodes.BNZ
const OP_BZ := CPUEnums.OPCcodes.BZ
const OP_CALL := CPUEnums.OPCcodes.CALL
const OP_CMP := CPUEnums.OPCcodes.CMP
const OP_DEC := CPUEnums.OPCcodes.DEC
const OP_HLT := CPUEnums.OPCcodes.HLT
const OP_INC := CPUEnums.OPCcodes.INC
const OP_INP := CPUEnums.OPCcodes.INP
const OP_INPZ := CPUEnums.OPCcodes.INPZ
const OP_JMP := CPUEnums.OPCcodes.JMP
const OP_LD := CPUEnums.OPCcodes.LD
const OP_NOP := CPUEnums.OPCcodes.NOP
const OP_NOT := CPUEnums.OPCcodes.NOT
const OP_OR := CPUEnums.OPCcodes.OR
const OP_OUTP := CPUEnums.OPCcodes.OUTP
const OP_OUTPZ := CPUEnums.OPCcodes.OUTPZ
const OP_RET := CPUEnums.OPCcodes.RET
const OP_ROL := CPUEnums.OPCcodes.ROL
const OP_ROR := CPUEnums.OPCcodes.ROR
const OP_SHL := CPUEnums.OPCcodes.SHL
const OP_SHR := CPUEnums.OPCcodes.SHR
const OP_SUB := CPUEnums.OPCcodes.SUB
const OP_XOR := CPUEnums.OPCcodes.XOR

const OPERAND_TAG_REG16 := CPUEnums.Operands.REG16
const OPERAND_TAG_REG8 := CPUEnums.Operands.REG8
const OPERAND_TAG_IMMEDIATE_8: int = CPUEnums.Operands.IMMEDIATE_8
const OPERAND_TAG_IMMEDIATE_16: int = CPUEnums.Operands.IMMEDIATE_16
const OPERAND_TAG_INDIRECT_REG := CPUEnums.Operands.INDIRECT_REG
const OPERAND_TAG_INDIRECT_IMM_8 := CPUEnums.Operands.INDIRECT_IMM_8
const OPERAND_TAG_INDIRECT_IMM_16 := CPUEnums.Operands.INDIRECT_IMM_16
const OPERAND_TAG_LABEL_REF := 0x06

const MAX_ADDRESS := 0xFFFF

@export var vm_state: VMState

var _halted := false


func is_halted() -> bool:
	return _halted


func load_program(bytecode: PackedByteArray, origin: int = 0, reset_state: bool = true) -> Dictionary:
	if vm_state == null:
		return _error("vm_state is not assigned.")
	if origin < 0 or origin > MAX_ADDRESS:
		return _error("Origin out of range: %d." % origin)
	if origin + bytecode.size() > (MAX_ADDRESS + 1):
		return _error("Program does not fit in memory.")

	if reset_state:
		vm_state.reset()
	else:
		vm_state.reset_cpu()

	vm_state.write_memory_block(origin, _packed_to_array(bytecode))
	vm_state.PC = origin
	_halted = false

	return {"ok": true, "message": "Program loaded."}


func run(max_steps: int = 100000) -> Dictionary:
	if vm_state == null:
		return _error("vm_state is not assigned.")

	var steps := 0
	while not _halted and steps < max_steps:
		var step_result := step()
		if not step_result.ok:
			return {
				"ok": false,
				"steps": steps,
				"halted": _halted,
				"error": step_result.error,
			}
		steps += 1

	if steps >= max_steps and not _halted:
		return {
			"ok": false,
			"steps": steps,
			"halted": false,
			"error": "Execution stopped after max_steps limit.",
		}

	return {
		"ok": true,
		"steps": steps,
		"halted": _halted,
	}


func step() -> Dictionary:
	if vm_state == null:
		return _error("vm_state is not assigned.")
	if _halted:
		return {"ok": true, "halted": true}

	var pc := vm_state.PC & 0xFFFF
	if pc < 0 or pc > MAX_ADDRESS:
		return _runtime_error("PC out of range: %d." % pc)

	var opcode := vm_state.read_memory(pc)
	var b1 := vm_state.read_memory((pc + 1) & 0xFFFF)
	var b2 := vm_state.read_memory((pc + 2) & 0xFFFF)
	var b3 := vm_state.read_memory((pc + 3) & 0xFFFF)

	var decode_result := _decode_operands(opcode, b1, b2, b3)
	if not decode_result.ok:
		return decode_result

	var operands: Array = decode_result.operands
	var next_pc: int = (pc + 4) & 0xFFFF

	vm_state.PC = next_pc
	var exec_result := _execute(opcode, operands, pc)
	if not exec_result.ok:
		return exec_result

	return {"ok": true, "halted": _halted}


func _decode_operands(opcode: int, b1: int, b2: int, b3: int) -> Dictionary:
	var operand_count := _operand_count_for_opcode(opcode)
	if operand_count < 0:
		return _runtime_error("Unknown opcode: 0x%02X" % opcode)

	if operand_count == 0:
		return {"ok": true, "operands": []}

	if operand_count == 1:
		var single_result := _decode_operand_with_payload(b1, b2, b3)
		if not single_result.ok:
			return single_result
		return {"ok": true, "operands": [single_result.operand]}

	var mode := _two_operand_immediate_mode(opcode)
	var looks_like_second_header := _is_decodable_header_only_operand(b2) and b3 == 0

	if mode == "none" or looks_like_second_header:
		var first_result := _decode_header_only_operand(b1)
		if not first_result.ok:
			return first_result
		var second_result := _decode_header_only_operand(b2)
		if not second_result.ok:
			return second_result
		return {
			"ok": true,
			"operands": [first_result.operand, second_result.operand],
		}

	var first_header_result := _decode_header_only_operand(b1)
	if not first_header_result.ok:
		return first_header_result

	var immediate_value := (b3 << 8) | b2
	var immediate_operand := {"kind": "immediate", "value": immediate_value}

	if mode == "first":
		return {
			"ok": true,
			"operands": [immediate_operand, first_header_result.operand],
		}

	if mode == "second":
		return {
			"ok": true,
			"operands": [first_header_result.operand, immediate_operand],
		}

	return _runtime_error("Unsupported decode mode for opcode 0x%02X." % opcode)


func _decode_operand_with_payload(header: int, lo: int, hi: int) -> Dictionary:
	var type_code := (header >> 4) & 0x0F
	var register_code := header & 0x0F
	var immediate_value := ((hi & 0xFF) << 8) | (lo & 0xFF)

	match type_code:
		OPERAND_TAG_REG16:
			if register_code >= 0x08:
				return _runtime_error("Invalid REG16 register code: 0x%X." % register_code)
			return {"ok": true, "operand": {"kind": "reg16", "id": register_code}}
		OPERAND_TAG_REG8:
			if register_code < 0x08:
				return _runtime_error("Invalid REG8 register code: 0x%X." % register_code)
			return {"ok": true, "operand": {"kind": "reg8", "id": register_code - 0x08}}
		OPERAND_TAG_INDIRECT_REG:
			var indirect_reg_result := _decode_register_operand(register_code)
			if not indirect_reg_result.ok:
				return indirect_reg_result
			return {
				"ok": true,
				"operand": {
					"kind": "indirect",
					"mode": "register",
					"reg_kind": indirect_reg_result.operand.kind,
					"id": indirect_reg_result.operand.id,
				},
			}
		OPERAND_TAG_IMMEDIATE_16, OPERAND_TAG_LABEL_REF:
			return {"ok": true, "operand": {"kind": "immediate", "value": immediate_value}}
		OPERAND_TAG_INDIRECT_IMM_16:
			return {
				"ok": true,
				"operand": {
					"kind": "indirect",
					"mode": "immediate",
					"address": immediate_value,
				},
			}
		_:
			return _runtime_error("Unknown operand type: 0x%X." % type_code)


func _decode_header_only_operand(header: int) -> Dictionary:
	var type_code := (header >> 4) & 0x0F
	var register_code := header & 0x0F

	match type_code:
		OPERAND_TAG_REG16, OPERAND_TAG_REG8:
			return _decode_register_operand_by_type(type_code, register_code)
		OPERAND_TAG_INDIRECT_REG:
			var reg_result := _decode_register_operand(register_code)
			if not reg_result.ok:
				return reg_result
			return {
				"ok": true,
				"operand": {
					"kind": "indirect",
					"mode": "register",
					"reg_kind": reg_result.operand.kind,
					"id": reg_result.operand.id,
				},
			}
		_:
			return _runtime_error("Header-only operand cannot use type 0x%X." % type_code)


func _decode_register_operand_by_type(type_code: int, register_code: int) -> Dictionary:
	if type_code == OPERAND_TAG_REG16:
		if register_code >= 0x08:
			return _runtime_error("Invalid REG16 register code: 0x%X." % register_code)
		return {"ok": true, "operand": {"kind": "reg16", "id": register_code}}

	if type_code == OPERAND_TAG_REG8:
		if register_code < 0x08:
			return _runtime_error("Invalid REG8 register code: 0x%X." % register_code)
		return {"ok": true, "operand": {"kind": "reg8", "id": register_code - 0x08}}

	return _runtime_error("Unknown register operand type 0x%X." % type_code)


func _decode_register_operand(register_code: int) -> Dictionary:
	if register_code <= 0x07:
		return {"ok": true, "operand": {"kind": "reg16", "id": register_code}}
	if register_code <= 0x0F:
		return {"ok": true, "operand": {"kind": "reg8", "id": register_code - 0x08}}
	return _runtime_error("Invalid register code: 0x%X." % register_code)


func _is_valid_header_byte(value: int) -> bool:
	var type_code := (value >> 4) & 0x0F
	return type_code == OPERAND_TAG_REG16 \
		or type_code == OPERAND_TAG_REG8 \
		or type_code == OPERAND_TAG_INDIRECT_REG


func _is_decodable_header_only_operand(header: int) -> bool:
	var type_code := (header >> 4) & 0x0F
	var register_code := header & 0x0F

	if type_code == OPERAND_TAG_REG16:
		return register_code <= 0x07
	if type_code == OPERAND_TAG_REG8:
		return register_code >= 0x08 and register_code <= 0x0F
	if type_code == OPERAND_TAG_INDIRECT_REG:
		return register_code <= 0x0F

	return false


func _operand_count_for_opcode(opcode: int) -> int:
	match opcode:
		OP_NOP, OP_RET, OP_HLT:
			return 0
		OP_INC, OP_DEC, OP_JMP, OP_CALL, OP_NOT, OP_SHL, OP_SHR, OP_ROL, OP_ROR, OP_BEQ, OP_BNE, OP_BLT, OP_BGT, OP_BGE, OP_BLE:
			return 1
		OP_LD, OP_ADD, OP_SUB, OP_CMP, OP_AND, OP_OR, OP_XOR, OP_BZ, OP_BNZ, OP_INP, OP_INPZ, OP_OUTP, OP_OUTPZ:
			return 2
		_:
			return -1


func _two_operand_immediate_mode(opcode: int) -> String:
	match opcode:
		OP_LD, OP_OR, OP_XOR:
			return "first"
		OP_BZ, OP_BNZ:
			return "second"
		_:
			return "none"


func _execute(opcode: int, operands: Array, instruction_pc: int) -> Dictionary:
	match opcode:
		OP_ADD:
			return _exec_add(operands)
		OP_AND:
			return _exec_logic_binary(operands, "and")
		OP_BEQ:
			return _exec_branch_conditional(operands, vm_state.FlagZ)
		OP_BGE:
			return _exec_branch_conditional(operands, vm_state.FlagN == vm_state.FlagO)
		OP_BGT:
			return _exec_branch_conditional(operands, (not vm_state.FlagZ) and (vm_state.FlagN == vm_state.FlagO))
		OP_BLE:
			return _exec_branch_conditional(operands, vm_state.FlagZ or (vm_state.FlagN != vm_state.FlagO))
		OP_BLT:
			return _exec_branch_conditional(operands, vm_state.FlagN != vm_state.FlagO)
		OP_BNE:
			return _exec_branch_conditional(operands, not vm_state.FlagZ)
		OP_BNZ:
			return _exec_bnz(operands)
		OP_BZ:
			return _exec_bz(operands)
		OP_CALL:
			return _exec_call(operands)
		OP_CMP:
			return _exec_cmp(operands)
		OP_DEC:
			return _exec_inc_dec(operands, -1)
		OP_HLT:
			_halted = true
			return {"ok": true}
		OP_INC:
			return _exec_inc_dec(operands, 1)
		OP_INP:
			return _exec_inp(operands)
		OP_INPZ:
			return _exec_inpz(operands)
		OP_JMP:
			return _exec_jmp(operands)
		OP_LD:
			return _exec_ld(operands)
		OP_NOP:
			return {"ok": true}
		OP_NOT:
			return _exec_not(operands)
		OP_OR:
			return _exec_logic_binary(operands, "or")
		OP_OUTP:
			return _exec_outp(operands)
		OP_OUTPZ:
			return _exec_outpz(operands)
		OP_RET:
			return _exec_ret()
		OP_ROL:
			return _exec_rotate_shift(operands, "rol")
		OP_ROR:
			return _exec_rotate_shift(operands, "ror")
		OP_SHL:
			return _exec_rotate_shift(operands, "shl")
		OP_SHR:
			return _exec_rotate_shift(operands, "shr")
		OP_SUB:
			return _exec_sub(operands)
		OP_XOR:
			return _exec_logic_binary(operands, "xor")
		_:
			return _runtime_error("Unknown opcode: 0x%02X at PC=0x%04X" % [opcode, instruction_pc])


func _exec_ld(operands: Array) -> Dictionary:
	if operands.size() != 2:
		return _runtime_error("ld expects 2 operands.")
	var src_value := _read_operand(operands[0])
	var dst_width := _operand_width(operands[1])
	var masked := src_value & _mask(dst_width)
	var write_result := _write_operand(operands[1], masked)
	if not write_result.ok:
		return write_result
	_set_zn(masked, dst_width)
	return {"ok": true}


func _exec_add(operands: Array) -> Dictionary:
	if operands.size() != 2:
		return _runtime_error("add expects 2 operands.")
	var a := _read_operand(operands[0])
	var b := _read_operand(operands[1])
	var width := _operand_width(operands[0])
	var max_val := _mask(width)
	var sum := a + b
	var result := sum & max_val
	var carry := sum > max_val
	var sign_mask := _sign_bit(width)
	var overflow := (((a ^ result) & (b ^ result)) & sign_mask) != 0
	var write_result := _write_operand(operands[0], result)
	if not write_result.ok:
		return write_result
	_set_flags(result, width, carry, overflow)
	return {"ok": true}


func _exec_sub(operands: Array) -> Dictionary:
	if operands.size() != 2:
		return _runtime_error("sub expects 2 operands.")
	var a := _read_operand(operands[0])
	var b := _read_operand(operands[1])
	var width := _operand_width(operands[0])
	var max_val := _mask(width)
	var diff := a - b
	var result := diff & max_val
	var carry := a >= b
	var sign_mask := _sign_bit(width)
	var overflow := (((a ^ b) & (a ^ result)) & sign_mask) != 0
	var write_result := _write_operand(operands[0], result)
	if not write_result.ok:
		return write_result
	_set_flags(result, width, carry, overflow)
	return {"ok": true}


func _exec_cmp(operands: Array) -> Dictionary:
	if operands.size() != 2:
		return _runtime_error("cmp expects 2 operands.")
	var a := _read_operand(operands[0])
	var b := _read_operand(operands[1])
	var width := _operand_width(operands[0])
	var max_val := _mask(width)
	var diff := a - b
	var result := diff & max_val
	var carry := a >= b
	var sign_mask := _sign_bit(width)
	var overflow := (((a ^ b) & (a ^ result)) & sign_mask) != 0
	_set_flags(result, width, carry, overflow)
	return {"ok": true}


func _exec_logic_binary(operands: Array, op_name: String) -> Dictionary:
	if operands.size() != 2:
		return _runtime_error("%s expects 2 operands." % op_name)
	var a := _read_operand(operands[0])
	var b := _read_operand(operands[1])
	var width := _operand_width(operands[0])
	var result := 0
	if op_name == "and":
		result = a & b
	elif op_name == "or":
		result = a | b
	else:
		result = a ^ b
	result &= _mask(width)
	var write_result := _write_operand(operands[0], result)
	if not write_result.ok:
		return write_result
	_set_flags(result, width, false, false)
	return {"ok": true}


func _exec_not(operands: Array) -> Dictionary:
	if operands.size() != 1:
		return _runtime_error("not expects 1 operand.")
	var width := _operand_width(operands[0])
	var value := _read_operand(operands[0])
	var result := (~value) & _mask(width)
	var write_result := _write_operand(operands[0], result)
	if not write_result.ok:
		return write_result
	_set_flags(result, width, false, false)
	return {"ok": true}


func _exec_inc_dec(operands: Array, delta: int) -> Dictionary:
	if operands.size() != 1:
		return _runtime_error("inc/dec expects 1 operand.")
	var width := _operand_width(operands[0])
	var max_val := _mask(width)
	var value := _read_operand(operands[0])
	var next := value + delta
	var result := next & max_val
	var carry := false
	if delta > 0:
		carry = next > max_val
	else:
		carry = value > 0
	var sign_mask := _sign_bit(width)
	var overflow := false
	if delta > 0:
		overflow = (value == (sign_mask - 1))
	else:
		overflow = (value == sign_mask)
	var write_result := _write_operand(operands[0], result)
	if not write_result.ok:
		return write_result
	_set_flags(result, width, carry, overflow)
	return {"ok": true}


func _exec_rotate_shift(operands: Array, mode: String) -> Dictionary:
	if operands.size() != 1:
		return _runtime_error("%s expects 1 operand." % mode)
	var width := _operand_width(operands[0])
	var mask := _mask(width)
	var sign_ := _sign_bit(width)
	var value := _read_operand(operands[0]) & mask
	var result := value
	var carry := false

	if mode == "rol":
		carry = (value & sign_) != 0
		result = ((value << 1) & mask) | (1 if carry else 0)
	elif mode == "ror":
		carry = (value & 0x1) != 0
		result = (value >> 1) | (sign_ if carry else 0)
	elif mode == "shl":
		carry = (value & sign_) != 0
		result = (value << 1) & mask
	elif mode == "shr":
		carry = (value & 0x1) != 0
		result = (value >> 1) & mask

	var write_result := _write_operand(operands[0], result)
	if not write_result.ok:
		return write_result
	_set_flags(result, width, carry, false)
	return {"ok": true}


func _exec_jmp(operands: Array) -> Dictionary:
	if operands.size() != 1:
		return _runtime_error("jmp expects 1 operand.")
	vm_state.PC = _read_operand(operands[0]) & 0xFFFF
	return {"ok": true}


func _exec_call(operands: Array) -> Dictionary:
	if operands.size() != 1:
		return _runtime_error("call expects 1 operand.")
	var ret_addr := vm_state.PC & 0xFFFF
	vm_state.push_stack(ret_addr)
	vm_state.PC = _read_operand(operands[0]) & 0xFFFF
	return {"ok": true}


func _exec_ret() -> Dictionary:
	var ret_addr := vm_state.pop_stack()
	vm_state.PC = ret_addr & 0xFFFF
	return {"ok": true}


func _exec_branch_conditional(operands: Array, condition: bool) -> Dictionary:
	if operands.size() != 1:
		return _runtime_error("branch expects 1 target operand.")
	if condition:
		vm_state.PC = _read_operand(operands[0]) & 0xFFFF
	return {"ok": true}


func _exec_bz(operands: Array) -> Dictionary:
	if operands.size() == 1:
		if vm_state.FlagZ:
			vm_state.PC = _read_operand(operands[0]) & 0xFFFF
		return {"ok": true}
	if operands.size() == 2:
		var test_value := _read_operand(operands[0])
		if test_value == 0:
			vm_state.PC = _read_operand(operands[1]) & 0xFFFF
		return {"ok": true}
	return _runtime_error("bz expects 1 or 2 operands.")


func _exec_bnz(operands: Array) -> Dictionary:
	if operands.size() == 1:
		if not vm_state.FlagZ:
			vm_state.PC = _read_operand(operands[0]) & 0xFFFF
		return {"ok": true}
	if operands.size() == 2:
		var test_value := _read_operand(operands[0])
		if test_value != 0:
			vm_state.PC = _read_operand(operands[1]) & 0xFFFF
		return {"ok": true}
	return _runtime_error("bnz expects 1 or 2 operands.")


func _exec_inp(operands: Array) -> Dictionary:
	if operands.size() != 2:
		return _runtime_error("inp expects 2 operands.")
	if not _is_writable(operands[0]):
		return _runtime_error("inp destination is not writable.")
	var port := _read_operand(operands[1]) & 0xFF
	var value := 0
	if vm_state.io_bus != null:
		value = vm_state.io_bus.read(port)
	value &= 0xFF
	var write_result := _write_operand(operands[0], value)
	if not write_result.ok:
		return write_result
	_set_zn(value, 8)
	return {"ok": true}


func _exec_inpz(operands: Array) -> Dictionary:
	if operands.size() != 2:
		return _runtime_error("inpz expects 2 operands.")
	if not _is_writable(operands[0]):
		return _runtime_error("inpz destination is not writable.")
	var base_port := _read_operand(operands[1]) & 0xFFFF
	var port := (base_port + (vm_state.I & 0xFFFF)) & 0xFF
	var value := 0
	if vm_state.io_bus != null:
		value = vm_state.io_bus.read(port)
	value &= 0xFF
	var write_result := _write_operand(operands[0], value)
	if not write_result.ok:
		return write_result
	_set_zn(value, 8)
	return {"ok": true}


func _exec_outp(operands: Array) -> Dictionary:
	if operands.size() != 2:
		return _runtime_error("outp expects 2 operands.")
	var port := _read_operand(operands[1]) & 0xFF
	var value := _read_operand(operands[0]) & 0xFF
	if vm_state.io_bus != null:
		vm_state.io_bus.write(port, value)
	_set_zn(value, 8)
	return {"ok": true}


func _exec_outpz(operands: Array) -> Dictionary:
	if operands.size() != 2:
		return _runtime_error("outpz expects 2 operands.")
	var base_port := _read_operand(operands[0]) & 0xFFFF
	var port := (base_port + (vm_state.I & 0xFFFF)) & 0xFF
	var value := _read_operand(operands[1]) & 0xFF
	if vm_state.io_bus != null:
		vm_state.io_bus.write(port, value)
	_set_zn(value, 8)
	return {"ok": true}


func _read_operand(operand: Dictionary) -> int:
	match String(operand.kind):
		"reg16":
			return _read_reg16(int(operand.id))
		"reg8":
			return _read_reg8(int(operand.id))
		"regpc":
			return vm_state.PC & 0xFFFF
		"immediate":
			return int(operand.value) & 0xFFFF
		"indirect":
			var address := _indirect_address(operand) & 0xFFFF
			return vm_state.read_memory(address)
		_:
			return 0


func _write_operand(operand: Dictionary, value: int) -> Dictionary:
	match String(operand.kind):
		"reg16":
			_write_reg16(int(operand.id), value & 0xFFFF)
			return {"ok": true}
		"reg8":
			_write_reg8(int(operand.id), value & 0xFF)
			return {"ok": true}
		"regpc":
			vm_state.PC = value & 0xFFFF
			return {"ok": true}
		"indirect":
			var address := _indirect_address(operand) & 0xFFFF
			vm_state.write_memory(address, value & 0xFF)
			return {"ok": true}
		_:
			return _runtime_error("Operand is not writable.")


func _is_writable(operand: Dictionary) -> bool:
	var kind := String(operand.kind)
	return kind == "reg16" or kind == "reg8" or kind == "regpc" or kind == "indirect"


func _indirect_address(operand: Dictionary) -> int:
	var mode := String(operand.get("mode", "register"))
	if mode == "immediate":
		return int(operand.get("address", 0)) & 0xFFFF

	var reg_kind := String(operand.get("reg_kind", "reg16"))
	var reg_id := int(operand.get("id", 0))
	if reg_kind == "reg8":
		return _read_reg8(reg_id)
	return _read_reg16(reg_id)


func _operand_width(operand: Dictionary) -> int:
	match String(operand.kind):
		"reg16", "regpc", "immediate":
			return 16
		"reg8", "indirect":
			return 8
		_:
			return 16


func _mask(width: int) -> int:
	if width <= 8:
		return 0xFF
	return 0xFFFF


func _sign_bit(width: int) -> int:
	if width <= 8:
		return 0x80
	return 0x8000


func _set_zn(result: int, width: int) -> void:
	var masked := result & _mask(width)
	vm_state.FlagZ = masked == 0
	vm_state.FlagN = (masked & _sign_bit(width)) != 0


func _set_flags(result: int, width: int, carry: bool, overflow: bool) -> void:
	_set_zn(result, width)
	vm_state.FlagC = carry
	vm_state.FlagO = overflow


func _read_reg16(index: int) -> int:
	match index:
		0:
			return vm_state.R0 & 0xFFFF
		1:
			return vm_state.R1 & 0xFFFF
		2:
			return vm_state.R2 & 0xFFFF
		3:
			return vm_state.R3 & 0xFFFF
		4:
			return vm_state.R4 & 0xFFFF
		5:
			return vm_state.R5 & 0xFFFF
		6:
			return vm_state.R6 & 0xFFFF
		7:
			return vm_state.R7 & 0xFFFF
		_:
			return 0


func _write_reg16(index: int, value: int) -> void:
	match index:
		0:
			vm_state.R0 = value
		1:
			vm_state.R1 = value
		2:
			vm_state.R2 = value
		3:
			vm_state.R3 = value
		4:
			vm_state.R4 = value
		5:
			vm_state.R5 = value
		6:
			vm_state.R6 = value
		7:
			vm_state.R7 = value


func _read_reg8(index: int) -> int:
	match index:
		0:
			return vm_state.B0 & 0xFF
		1:
			return vm_state.B1 & 0xFF
		2:
			return vm_state.B2 & 0xFF
		3:
			return vm_state.B3 & 0xFF
		4:
			return vm_state.B4 & 0xFF
		5:
			return vm_state.B5 & 0xFF
		6:
			return vm_state.B6 & 0xFF
		7:
			return vm_state.B7 & 0xFF
		_:
			return 0


func _write_reg8(index: int, value: int) -> void:
	match index:
		0:
			vm_state.B0 = value
		1:
			vm_state.B1 = value
		2:
			vm_state.B2 = value
		3:
			vm_state.B3 = value
		4:
			vm_state.B4 = value
		5:
			vm_state.B5 = value
		6:
			vm_state.B6 = value
		7:
			vm_state.B7 = value


func _packed_to_array(packed: PackedByteArray) -> Array:
	var out: Array = []
	for b in packed:
		out.append(int(b))
	return out


func _runtime_error(message: String) -> Dictionary:
	_halted = true
	push_error(message)
	return {
		"ok": false,
		"error": message,
	}


func _error(message: String) -> Dictionary:
	push_error(message)
	return {
		"ok": false,
		"error": message,
	}
