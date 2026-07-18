class_name Compiler
extends Node


const MAX_MEMORY_SIZE := 65536
const DEFAULT_ORIGIN := 0
const INSTRUCTION_SIZE := 4

const OP_CODES := {
	"add": CPUEnums.OPCcodes.ADD,
	"and": CPUEnums.OPCcodes.AND,
	"beq": CPUEnums.OPCcodes.BEQ,
	"bge": CPUEnums.OPCcodes.BGE,
	"bgt": CPUEnums.OPCcodes.BGT,
	"ble": CPUEnums.OPCcodes.BLE,
	"blt": CPUEnums.OPCcodes.BLT,
	"bne": CPUEnums.OPCcodes.BNE,
	"bnz": CPUEnums.OPCcodes.BNZ,
	"bz": CPUEnums.OPCcodes.BZ,
	"call": CPUEnums.OPCcodes.CALL,
	"cmp": CPUEnums.OPCcodes.CMP,
	"dec": CPUEnums.OPCcodes.DEC,
	"hlt": CPUEnums.OPCcodes.HLT,
	"inc": CPUEnums.OPCcodes.INC,
	"inp": CPUEnums.OPCcodes.INP,
	"inpz": CPUEnums.OPCcodes.INPZ,
	"jmp": CPUEnums.OPCcodes.JMP,
	"ld": CPUEnums.OPCcodes.LD,
	"nop": CPUEnums.OPCcodes.NOP,
	"not": CPUEnums.OPCcodes.NOT,
	"or": CPUEnums.OPCcodes.OR,
	"outp": CPUEnums.OPCcodes.OUTP,
	"outpz": CPUEnums.OPCcodes.OUTPZ,
	"ret": CPUEnums.OPCcodes.RET,
	"rol": CPUEnums.OPCcodes.ROL,
	"ror": CPUEnums.OPCcodes.ROR,
	"shl": CPUEnums.OPCcodes.SHL,
	"shr": CPUEnums.OPCcodes.SHR,
	"sub": CPUEnums.OPCcodes.SUB,
	"xor": CPUEnums.OPCcodes.XOR,
}

const OPERAND_TAG_REG16 := CPUEnums.Operands.REG16
const OPERAND_TAG_REG8 := CPUEnums.Operands.REG8
const OPERAND_TAG_INDIRECT_REG := CPUEnums.Operands.INDIRECT_REG
const OPERAND_TAG_INDIRECT_IMM_8 := CPUEnums.Operands.INDIRECT_IMM_8
const OPERAND_TAG_INDIRECT_IMM_16 := CPUEnums.Operands.INDIRECT_IMM_16
const OPERAND_TAG_IMMEDIATE_8 := CPUEnums.Operands.IMMEDIATE_8
const OPERAND_TAG_IMMEDIATE_16 := CPUEnums.Operands.IMMEDIATE_16
const OPERAND_TAG_LABEL_REF := 0x06

const CodeParserScript = preload("res://scripts/code_parser.gd")

var _parser: CodeParser = CodeParserScript.new()


func compile(source: String) -> Dictionary:
	var parser_result := _get_parser().parse(source)
	if not parser_result.ok:
		return {
			"ok": false,
			"bytes": PackedByteArray(),
			"origin": DEFAULT_ORIGIN,
			"labels": {},
			"errors": parser_result.errors,
		}

	var program: Array = parser_result.program
	var labels: Dictionary = {}
	var errors: Array = []

	var pass1 := _build_label_table(program, labels)
	for error_item in pass1.errors:
		errors.append(error_item)
	if not errors.is_empty():
		return {
			"ok": false,
			"bytes": PackedByteArray(),
			"origin": DEFAULT_ORIGIN,
			"labels": labels,
			"errors": errors,
		}

	var pass2 := _emit_program(program, labels)
	for error_item in pass2.errors:
		errors.append(error_item)

	if not errors.is_empty():
		return {
			"ok": false,
			"bytes": PackedByteArray(),
			"origin": DEFAULT_ORIGIN,
			"labels": labels,
			"errors": errors,
		}

	return {
		"ok": true,
		"bytes": pass2.bytes,
		"origin": pass2.origin,
		"labels": labels,
		"errors": [],
	}


func compile_into_vm_state(source: String, vm_state: VMState) -> Dictionary:
	var result := compile(source)
	if not result.ok:
		return result

	vm_state.reset()
	vm_state.write_memory_block(result.origin, _packed_to_array(result.bytes))
	for label in result.labels.keys():
		vm_state.define_label(label, result.labels[label])

	return result


func _get_parser() -> CodeParser:
	if _parser == null:
		_parser = CodeParserScript.new()
	return _parser


func _build_label_table(program: Array, out_labels: Dictionary) -> Dictionary:
	var errors: Array = []
	var address := DEFAULT_ORIGIN

	for line_data in program:
		if line_data.label != null:
			var label_name := String(line_data.label)
			if out_labels.has(label_name):
				errors.append(_make_error(line_data.line, 1, "Duplicate label '%s'." % label_name))
			else:
				out_labels[label_name] = address

		if line_data.instruction == null:
			continue

		var op := String(line_data.instruction.op)
		var args: Array = line_data.instruction.args

		if op == "org":
			if args.is_empty() or args[0].kind != "immediate":
				errors.append(_make_error(line_data.line, 1, ".org expects one immediate operand."))
				continue
			address = int(args[0].value)
			if address < 0 or address >= MAX_MEMORY_SIZE:
				errors.append(_make_error(line_data.line, 1, ".org address out of range: %d." % address))
			continue

		var size_result := _estimate_size(op, args)
		if size_result.error != "":
			errors.append(_make_error(line_data.line, 1, size_result.error))
			continue

		address += size_result.size
		if address > MAX_MEMORY_SIZE:
			errors.append(_make_error(line_data.line, 1, "Program exceeds memory limit of %d bytes." % MAX_MEMORY_SIZE))
			break

	return {"errors": errors}


func _emit_program(program: Array, labels: Dictionary) -> Dictionary:
	var errors: Array = []
	var memory_map: Dictionary = {}
	var address := DEFAULT_ORIGIN
	var min_addr := MAX_MEMORY_SIZE
	var max_addr := -1

	for line_data in program:
		if line_data.instruction == null:
			continue

		var op := String(line_data.instruction.op)
		var args: Array = line_data.instruction.args

		if op == "org":
			address = int(args[0].value)
			continue

		var emit_result := _emit_line(op, args, labels, line_data.line)
		for error_item in emit_result.errors:
			errors.append(error_item)
		if not emit_result.errors.is_empty():
			continue

		var line_bytes: PackedByteArray = emit_result.bytes
		for i in range(line_bytes.size()):
			var target_address := address + i
			if target_address < 0 or target_address >= MAX_MEMORY_SIZE:
				errors.append(_make_error(line_data.line, 1, "Address out of range while emitting bytecode."))
				break
			if memory_map.has(target_address):
				errors.append(_make_error(line_data.line, 1, "Memory overlap at address 0x%04X." % target_address))
				break
			memory_map[target_address] = int(line_bytes[i])
			min_addr = mini(min_addr, target_address)
			max_addr = maxi(max_addr, target_address)

		address += line_bytes.size()
		if address > MAX_MEMORY_SIZE:
			errors.append(_make_error(line_data.line, 1, "Program exceeds memory limit of %d bytes." % MAX_MEMORY_SIZE))
			break

	if not errors.is_empty():
		return {
			"bytes": PackedByteArray(),
			"origin": DEFAULT_ORIGIN,
			"errors": errors,
		}

	if max_addr < min_addr:
		return {
			"bytes": PackedByteArray(),
			"origin": DEFAULT_ORIGIN,
			"errors": [],
		}

	var bytes := PackedByteArray()
	bytes.resize(max_addr - min_addr + 1)
	bytes.fill(0)
	for addr in memory_map.keys():
		bytes[addr - min_addr] = memory_map[addr]

	return {
		"bytes": bytes,
		"origin": min_addr,
		"errors": [],
	}


func _estimate_size(op: String, args: Array) -> Dictionary:
	if op == "db":
		return {"size": args.size(), "error": ""}
	if op == "dw":
		return {"size": args.size() * 2, "error": ""}
	if op == "ds":
		if args.size() != 1 or args[0].kind != "string":
			return {"size": 0, "error": "ds expects one string operand."}
		var raw_literal := String(args[0].get("raw", ""))
		var ds_bytes := _decode_ds_literal_bytes(raw_literal)
		return {"size": ds_bytes.size(), "error": ""}
	if not OP_CODES.has(op):
		return {"size": 0, "error": "Unsupported opcode '%s'." % op}
	if args.size() > 2:
		return {"size": 0, "error": "Opcode '%s' supports at most 2 operands in 4-byte syntax." % op}

	return {"size": INSTRUCTION_SIZE, "error": ""}


func _emit_line(op: String, args: Array, labels: Dictionary, line_number: int) -> Dictionary:
	var errors: Array = []
	var out := PackedByteArray()

	if op == "db":
		for operand in args:
			if operand.kind != "immediate":
				errors.append(_make_error(line_number, int(operand.column), "db only accepts immediate values."))
				continue
			var value := int(operand.value)
			if value < 0 or value > 0xFF:
				errors.append(_make_error(line_number, int(operand.column), "db value out of range (0..255): %d." % value))
				continue
			out.append(value)
		return {"bytes": out, "errors": errors}

	if op == "dw":
		for operand in args:
			if operand.kind != "immediate":
				errors.append(_make_error(line_number, int(operand.column), "dw only accepts immediate values."))
				continue
			var value := int(operand.value)
			if value < 0 or value > 0xFFFF:
				errors.append(_make_error(line_number, int(operand.column), "dw value out of range (0..65535): %d." % value))
				continue
			_emit_u16(out, value)
		return {"bytes": out, "errors": errors}

	if op == "ds":
		if args.size() != 1 or args[0].kind != "string":
			errors.append(_make_error(line_number, 1, "ds expects exactly one string operand."))
			return {"bytes": out, "errors": errors}
		var raw_literal := String(args[0].get("raw", ""))
		out.append_array(_decode_ds_literal_bytes(raw_literal))
		return {"bytes": out, "errors": errors}

	if not OP_CODES.has(op):
		errors.append(_make_error(line_number, 1, "Unsupported opcode '%s'." % op))
		return {"bytes": out, "errors": errors}
	if args.size() > 2:
		errors.append(_make_error(line_number, 1, "Opcode '%s' supports at most 2 operands in 4-byte syntax." % op))
		return {"bytes": out, "errors": errors}

	# Fixed-size instruction: [opcode][operand/payload][operand/payload][operand/padding]
	out.resize(INSTRUCTION_SIZE)
	out[0] = int(OP_CODES[op])
	out[1] = 0
	out[2] = 0
	out[3] = 0

	if args.size() == 1:
		var arg0: Dictionary = args[0]
		if _is_immediate_like(arg0):
			var immediate_result := _resolve_immediate_value(arg0, labels, line_number)
			if immediate_result.error != null:
				errors.append(immediate_result.error)
				return {"bytes": PackedByteArray(), "errors": errors}
			out[1] = _pack_operand_header(_operand_type_code(arg0), 0)
			var value: int = int(immediate_result.value)
			out[2] = value & 0xFF
			out[3] = (value >> 8) & 0xFF
		else:
			var header_result := _encode_operand_header(arg0, line_number)
			if header_result.error != null:
				errors.append(header_result.error)
				return {"bytes": PackedByteArray(), "errors": errors}
			out[1] = int(header_result.header)

	if args.size() == 2:
		var arg_a: Dictionary = args[0]
		var arg_b: Dictionary = args[1]
		var a_is_immediate := _is_immediate_like(arg_a)
		var b_is_immediate := _is_immediate_like(arg_b)

		if a_is_immediate and b_is_immediate:
			errors.append(_make_error(line_number, int(arg_b.column), "4-byte syntax cannot encode two immediate operands in one instruction."))
			return {"bytes": PackedByteArray(), "errors": errors}

		if a_is_immediate or b_is_immediate:
			var header_operand: Dictionary = arg_b if a_is_immediate else arg_a
			var immediate_operand: Dictionary = arg_a if a_is_immediate else arg_b

			var header_result := _encode_operand_header(header_operand, line_number)
			if header_result.error != null:
				errors.append(header_result.error)
				return {"bytes": PackedByteArray(), "errors": errors}

			var immediate_result := _resolve_immediate_value(immediate_operand, labels, line_number)
			if immediate_result.error != null:
				errors.append(immediate_result.error)
				return {"bytes": PackedByteArray(), "errors": errors}

			out[1] = int(header_result.header)
			var immediate_value: int = int(immediate_result.value)
			out[2] = immediate_value & 0xFF
			out[3] = (immediate_value >> 8) & 0xFF
		else:
			var first_header_result := _encode_operand_header(arg_a, line_number)
			if first_header_result.error != null:
				errors.append(first_header_result.error)
				return {"bytes": PackedByteArray(), "errors": errors}

			var second_header_result := _encode_operand_header(arg_b, line_number)
			if second_header_result.error != null:
				errors.append(second_header_result.error)
				return {"bytes": PackedByteArray(), "errors": errors}

			out[1] = int(first_header_result.header)
			out[2] = int(second_header_result.header)

	return {"bytes": out, "errors": errors}


func _is_immediate_like(operand: Dictionary) -> bool:
	var kind := String(operand.kind)
	if kind == "immediate" or kind == "label":
		return true
	if kind == "indirect":
		var mode := String(operand.get("indirect_mode", "register"))
		return mode == "immediate" or mode == "immediate_label"
	return false


func _encode_operand_header(operand: Dictionary, line_number: int) -> Dictionary:
	var kind := String(operand.kind)
	var type_code := _operand_type_code(operand)

	if type_code < 0:
		return {
			"header": 0,
			"error": _make_error(line_number, int(operand.column), "Cannot encode operand kind '%s'." % kind),
		}

	if kind == "immediate" or kind == "label":
		return {
			"header": _pack_operand_header(type_code, 0),
			"error": null,
		}

	var reg_result := _register_code_for_operand(operand, line_number)
	if reg_result.error != null:
		return {
			"header": 0,
			"error": reg_result.error,
		}

	return {
		"header": _pack_operand_header(type_code, int(reg_result.code)),
		"error": null,
	}


func _operand_type_code(operand: Dictionary) -> int:
	match String(operand.kind):
		"reg16":
			return OPERAND_TAG_REG16
		"reg8":
			return OPERAND_TAG_REG8
		"indirect":
			var mode := String(operand.get("indirect_mode", "register"))
			if mode == "immediate" or mode == "immediate_label":
				return OPERAND_TAG_INDIRECT_IMM_16
			return OPERAND_TAG_INDIRECT_REG
		"immediate":
			var immediate_bits := int(operand.get("immediate_bits", 16))
			if immediate_bits <= 8:
				return OPERAND_TAG_IMMEDIATE_8
			return OPERAND_TAG_IMMEDIATE_16
		"label":
			return OPERAND_TAG_LABEL_REF
		_:
			return -1


func _register_code_for_operand(operand: Dictionary, line_number: int) -> Dictionary:
	var kind := String(operand.kind)
	if kind == "reg16" or kind == "reg8":
		return _register_code(String(operand.value), int(operand.column), line_number)
	if kind == "indirect":
		var mode := String(operand.get("indirect_mode", "register"))
		if mode == "immediate" or mode == "immediate_label":
			return {
				"code": 0,
				"error": null,
			}
		return _register_code(String(operand.register), int(operand.column), line_number)
	if kind == "regpc":
		return {
			"code": 0,
			"error": _make_error(line_number, int(operand.column), "Register 'pc' is not encodable in 4-bit register code."),
		}
	return {
		"code": 0,
		"error": _make_error(line_number, int(operand.column), "Operand kind '%s' has no register code." % kind),
	}


func _register_code(register_name: String, column: int, line_number: int) -> Dictionary:
	if register_name.length() < 2:
		return {
			"code": 0,
			"error": _make_error(line_number, column, "Invalid register '%s'." % register_name),
		}

	if register_name.begins_with("r"):
		var reg16_id := int(register_name.substr(1))
		if reg16_id < 0 or reg16_id > 7:
			return {
				"code": 0,
				"error": _make_error(line_number, column, "Register '%s' out of range for r0-r7." % register_name),
			}
		return {"code": reg16_id, "error": null}

	if register_name.begins_with("b"):
		var reg8_id := int(register_name.substr(1))
		if reg8_id < 0 or reg8_id > 7:
			return {
				"code": 0,
				"error": _make_error(line_number, column, "Register '%s' out of range for b0-b7." % register_name),
			}
		return {"code": 0x08 + reg8_id, "error": null}

	return {
		"code": 0,
		"error": _make_error(line_number, column, "Invalid register '%s'." % register_name),
	}


func _resolve_immediate_value(operand: Dictionary, labels: Dictionary, line_number: int) -> Dictionary:
	var kind := String(operand.kind)
	if kind == "immediate":
		return {"value": int(operand.value) & 0xFFFF, "error": null}

	if kind == "label":
		var label_name := String(operand.value)
		if not labels.has(label_name):
			return {
				"value": 0,
				"error": _make_error(line_number, int(operand.column), "Undefined label '%s'." % label_name),
			}
		return {"value": int(labels[label_name]) & 0xFFFF, "error": null}

	if kind == "indirect":
		var mode := String(operand.get("indirect_mode", "register"))
		if mode == "immediate":
			return {"value": int(operand.value) & 0xFFFF, "error": null}
		if mode == "immediate_label":
			var indirect_label := String(operand.value)
			if not labels.has(indirect_label):
				return {
					"value": 0,
					"error": _make_error(line_number, int(operand.column), "Undefined label '%s'." % indirect_label),
				}
			return {"value": int(labels[indirect_label]) & 0xFFFF, "error": null}

	return {
		"value": 0,
		"error": _make_error(line_number, int(operand.column), "Operand kind '%s' is not immediate-like." % kind),
	}


func _decode_ds_literal_bytes(raw: String) -> PackedByteArray:
	if raw.length() < 2:
		return raw.to_utf8_buffer()

	var inner := raw.substr(1, raw.length() - 2)
	var out := PackedByteArray()
	var i := 0

	while i < inner.length():
		var c := inner[i]
		if c != "\\":
			out.append_array(c.to_utf8_buffer())
			i += 1
			continue

		if i + 1 >= inner.length():
			out.append_array("\\".to_utf8_buffer())
			break

		var esc := inner[i + 1]
		match esc:
			"n":
				out.append(0x0A)
				i += 2
			"r":
				out.append(0x0D)
				i += 2
			"\\":
				out.append(0x5C)
				i += 2
			'"':
				out.append(0x22)
				i += 2
			"x":
				if i + 3 < inner.length() and _is_hex_digit(inner[i + 2]) and _is_hex_digit(inner[i + 3]):
					var hex_text := inner.substr(i + 2, 2)
					out.append(hex_text.hex_to_int() & 0xFF)
					i += 4
				else:
					out.append_array("\\x".to_utf8_buffer())
					i += 2
			_:
				out.append_array(("\\" + esc).to_utf8_buffer())
				i += 2

	return out


func _is_hex_digit(c: String) -> bool:
	return (c >= "0" and c <= "9") or (c >= "a" and c <= "f") or (c >= "A" and c <= "F")


func _pack_operand_header(type_code: int, register_code: int) -> int:
	return ((type_code & 0x0F) << 4) | (register_code & 0x0F)


func _register_id(register_name: String) -> int:
	if register_name.length() < 2:
		return 0
	return int(register_name.substr(1))


func _emit_u16(out: PackedByteArray, value: int) -> void:
	var clamped := value & 0xFFFF
	out.append(clamped & 0xFF)
	out.append((clamped >> 8) & 0xFF)


func _packed_to_array(packed: PackedByteArray) -> Array:
	var out: Array = []
	for item in packed:
		out.append(int(item))
	return out


func _make_error(line_number: int, column: int, message: String) -> Dictionary:
	return {
		"line": line_number,
		"column": column,
		"message": message,
	}
