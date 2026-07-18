class_name CodeParser
extends Node


const INSTRUCTION_SET := {
	"org": true,
	"add": true,
	"and": true,
	"beq": true,
	"bge": true,
	"bgt": true,
	"ble": true,
	"blt": true,
	"bne": true,
	"bnz": true,
	"bz": true,
	"call": true,
	"cmp": true,
	"dec": true,
	"hlt": true,
	"inc": true,
	"inp": true,
	"inpz": true,
	"jmp": true,
	"ld": true,
	"nop": true,
	"not": true,
	"or": true,
	"outp": true,
	"outpz": true,
	"ret": true,
	"rol": true,
	"ror": true,
	"shl": true,
	"shr": true,
	"sub": true,
	"xor": true,
	"db": true,
	"dw": true,
	"ds": true,
}

const REGISTER_16 := {
	"r0": true,
	"r1": true,
	"r2": true,
	"r3": true,
	"r4": true,
	"r5": true,
	"r6": true,
	"r7": true,
}

const REGISTER_8 := {
	"b0": true,
	"b1": true,
	"b2": true,
	"b3": true,
	"b4": true,
	"b5": true,
	"b6": true,
	"b7": true,
}


func parse(source: String) -> Dictionary:
	var result := {
		"ok": true,
		"program": [],
		"errors": [],
	}

	var lines := source.split("\n", false)
	for i in range(lines.size()):
		var line_number := i + 1
		var line := lines[i].trim_suffix("\r")
		var line_result := _parse_line(line, line_number)

		if not line_result.errors.is_empty():
			result.ok = false
			for error_item in line_result.errors:
				result.errors.append(error_item)

		if line_result.line_data != null:
			result.program.append(line_result.line_data)

	return result


func _parse_line(line: String, line_number: int) -> Dictionary:
	var token_result := _tokenize_line(line, line_number)
	var tokens: Array = token_result.tokens
	var errors: Array = token_result.errors

	if not errors.is_empty():
		return {"line_data": null, "errors": errors}

	if tokens.is_empty():
		return {"line_data": null, "errors": []}

	var idx := 0
	var line_data := {
		"line": line_number,
		"label": null,
		"instruction": null,
	}

	if _is_token(tokens, idx, "ID") and _is_token(tokens, idx + 1, "COLON"):
		line_data.label = tokens[idx].value
		idx += 2

	if idx >= tokens.size():
		return {"line_data": line_data, "errors": []}

	if not _is_token(tokens, idx, "ID") and not _is_token(tokens, idx, "DIRECTIVE"):
		errors.append(_make_error(line_number, tokens[idx].column, "Expected instruction name."))
		return {"line_data": line_data, "errors": errors}

	var op_raw := String(tokens[idx].value).to_lower()
	var op := op_raw.substr(1) if op_raw.begins_with(".") else op_raw
	idx += 1

	if not INSTRUCTION_SET.has(op):
		errors.append(_make_error(line_number, tokens[idx - 1].column, "Unknown instruction: '%s'." % op_raw))
		return {"line_data": line_data, "errors": errors}

	var parse_result := _parse_instruction(op, tokens, idx, line_number)
	for error_item in parse_result.errors:
		errors.append(error_item)

	if errors.is_empty():
		line_data.instruction = {
			"op": op,
			"args": parse_result.operands,
		}

	return {
		"line_data": line_data as Variant if errors.is_empty() else null,
		"errors": errors,
	}


func _parse_instruction(op: String, tokens: Array, idx: int, line_number: int) -> Dictionary:
	match op:
		"org":
			return _parse_fixed_operands(op, tokens, idx, line_number, [["immediate"]])
		"add", "and", "cmp", "sub":
			return _parse_fixed_operands(op, tokens, idx, line_number, [["reg16", "reg8", "indirect"], ["reg16", "reg8", "indirect"]])
		"call":
			return _parse_fixed_operands(op, tokens, idx, line_number, [["reg16", "indirect", "immediate", "label"]])
		"ld":
			return _parse_ld_operands(tokens, idx, line_number)
		"db", "dw":
			return _parse_repeating_immediates(op, tokens, idx, line_number)
		"ds":
			return _parse_fixed_operands(op, tokens, idx, line_number, [["string"]])
		"dec", "inc", "not":
			return _parse_fixed_operands(op, tokens, idx, line_number, [["reg16", "reg8", "indirect"]])
		"hlt", "nop", "ret":
			return _parse_no_operands(op, tokens, idx, line_number)
		"inp":
			return _parse_fixed_operands(op, tokens, idx, line_number, [["reg8"], ["reg8", "indirect"]])
		"inpz":
			return _parse_fixed_operands(op, tokens, idx, line_number, [["reg8"], ["reg16"]])
		"jmp":
			return _parse_fixed_operands(op, tokens, idx, line_number, [["indirect", "immediate", "label", "reg16"]])
		"outp":
			return _parse_fixed_operands(op, tokens, idx, line_number, [["reg16", "reg8", "indirect"], ["reg8"]])
		"outpz":
			return _parse_fixed_operands(op, tokens, idx, line_number, [["reg16"], ["reg8"]])
		"bz":
			return _parse_bz(tokens, idx, line_number)
		"bnz":
			return _parse_bnz(tokens, idx, line_number)
		"beq", "bne", "blt", "bgt", "bge", "ble":
			return _parse_fixed_operands(op, tokens, idx, line_number, [["reg16", "immediate", "label"]])
		"or", "xor":
			return _parse_fixed_operands(op, tokens, idx, line_number, [["reg16", "reg8", "indirect", "immediate"], ["reg16", "reg8", "indirect"]])
		"rol", "ror", "shl", "shr":
			return _parse_fixed_operands(op, tokens, idx, line_number, [["reg16", "reg8"]])
		_:
			return {
				"operands": [],
				"errors": [_make_error(line_number, 1, "Instruction '%s' is not implemented in parser." % op)],
			}


func _parse_no_operands(op: String, tokens: Array, idx: int, line_number: int) -> Dictionary:
	if idx < tokens.size():
		return {
			"operands": [],
			"errors": [_make_error(line_number, tokens[idx].column, "Instruction '%s' does not take operands." % op)],
		}
	return {"operands": [], "errors": []}


func _parse_fixed_operands(op: String, tokens: Array, idx: int, line_number: int, expected: Array) -> Dictionary:
	var operands_result := _parse_operand_list(tokens, idx, line_number)
	var operands: Array = operands_result.operands
	var errors: Array = operands_result.errors

	if not errors.is_empty():
		return {"operands": operands, "errors": errors}

	if operands.size() != expected.size():
		var col := 1
		if idx < tokens.size():
			col = tokens[idx].column
		errors.append(_make_error(line_number, col, "Instruction '%s' expects %d operand(s), got %d." % [op, expected.size(), operands.size()]))
		return {"operands": operands, "errors": errors}

	for i in range(expected.size()):
		if not _operand_kind_allowed(operands[i], expected[i]):
			errors.append(_make_error(line_number, operands[i].column, "Invalid operand %d for '%s'." % [i + 1, op]))

	return {"operands": operands, "errors": errors}


func _parse_ld_operands(tokens: Array, idx: int, line_number: int) -> Dictionary:
	var parse_result := _parse_fixed_operands("ld", tokens, idx, line_number, [["reg16", "reg8", "indirect", "immediate", "label"], ["reg16", "reg8", "indirect"]])
	var operands: Array = parse_result.operands
	var errors: Array = parse_result.errors

	if not errors.is_empty() or operands.size() != 2:
		return parse_result

	var source: Dictionary = operands[0]
	var destination: Dictionary = operands[1]
	var destination_is_byte_sink: bool = destination.kind == "reg8" or destination.kind == "indirect"

	if source.kind == "immediate":
		if destination_is_byte_sink:
			var value := int(source.value)
			if value < 0 or value > 0xFF:
				errors.append(_make_error(line_number, int(source.column), "Immediate source for 'ld' into byte destination must be in range 0..255, got %d." % value))
			else:
				source.immediate_bits = 8
		else:
			source.immediate_bits = 16

	return {"operands": operands, "errors": errors}


func _parse_repeating_immediates(op: String, tokens: Array, idx: int, line_number: int) -> Dictionary:
	if idx >= tokens.size():
		return {"operands": [], "errors": []}

	var operands_result := _parse_operand_list(tokens, idx, line_number)
	var operands: Array = operands_result.operands
	var errors: Array = operands_result.errors

	if not errors.is_empty():
		return {"operands": operands, "errors": errors}

	for operand in operands:
		if operand.kind != "immediate":
			errors.append(_make_error(line_number, operand.column, "Instruction '%s' accepts immediate values only." % op))

	return {"operands": operands, "errors": errors}


func _parse_bz(tokens: Array, idx: int, line_number: int) -> Dictionary:
	var errors: Array = []
	var operands: Array = []

	if idx >= tokens.size():
		errors.append(_make_error(line_number, 1, "Instruction 'bz' expects at least a target operand."))
		return {"operands": operands, "errors": errors}

	if _is_token(tokens, idx, "COMMA"):
		idx += 1
	else:
		var first := _parse_operand(tokens, idx, line_number)
		if first.error != null:
			errors.append(first.error)
			return {"operands": operands, "errors": errors}
		if not _operand_kind_allowed(first.operand, ["reg16", "reg8", "indirect"]):
			errors.append(_make_error(line_number, first.operand.column, "Invalid first operand for 'bz'."))
		operands.append(first.operand)
		idx = first.next_idx

		if not _is_token(tokens, idx, "COMMA"):
			var col = tokens[idx - 1].column + 1
			if idx < tokens.size():
				col = tokens[idx].column
			errors.append(_make_error(line_number, col, "Expected ',' in instruction 'bz'."))
			return {"operands": operands, "errors": errors}
		idx += 1

	if idx >= tokens.size():
		errors.append(_make_error(line_number, 1, "Missing target operand for 'bz'."))
		return {"operands": operands, "errors": errors}

	var second := _parse_operand(tokens, idx, line_number)
	if second.error != null:
		errors.append(second.error)
		return {"operands": operands, "errors": errors}

	if not _operand_kind_allowed(second.operand, ["reg16", "immediate", "label"]):
		errors.append(_make_error(line_number, second.operand.column, "Invalid target operand for 'bz'."))

	operands.append(second.operand)
	idx = second.next_idx

	if idx < tokens.size():
		errors.append(_make_error(line_number, tokens[idx].column, "Unexpected token after 'bz' operands."))

	return {"operands": operands, "errors": errors}


func _parse_bnz(tokens: Array, idx: int, line_number: int) -> Dictionary:
	var errors: Array = []
	var operands: Array = []

	if idx >= tokens.size():
		errors.append(_make_error(line_number, 1, "Instruction 'bnz' expects at least a target operand."))
		return {"operands": operands, "errors": errors}

	if _is_token(tokens, idx, "COMMA"):
		idx += 1
	else:
		var first := _parse_operand(tokens, idx, line_number)
		if first.error != null:
			errors.append(first.error)
			return {"operands": operands, "errors": errors}
		if not _operand_kind_allowed(first.operand, ["reg16", "reg8", "indirect"]):
			errors.append(_make_error(line_number, first.operand.column, "Invalid first operand for 'bnz'."))
		operands.append(first.operand)
		idx = first.next_idx

		if not _is_token(tokens, idx, "COMMA"):
			var col = tokens[idx - 1].column + 1
			if idx < tokens.size():
				col = tokens[idx].column
			errors.append(_make_error(line_number, col, "Expected ',' in instruction 'bnz'."))
			return {"operands": operands, "errors": errors}
		idx += 1

	if idx >= tokens.size():
		errors.append(_make_error(line_number, 1, "Missing target operand for 'bnz'."))
		return {"operands": operands, "errors": errors}

	var second := _parse_operand(tokens, idx, line_number)
	if second.error != null:
		errors.append(second.error)
		return {"operands": operands, "errors": errors}

	if not _operand_kind_allowed(second.operand, ["reg16", "label"]):
		errors.append(_make_error(line_number, second.operand.column, "Invalid target operand for 'bnz'."))

	operands.append(second.operand)
	idx = second.next_idx

	if idx < tokens.size():
		errors.append(_make_error(line_number, tokens[idx].column, "Unexpected token after 'bnz' operands."))

	return {"operands": operands, "errors": errors}


func _parse_operand_list(tokens: Array, idx: int, line_number: int) -> Dictionary:
	var errors: Array = []
	var operands: Array = []
	var expect_operand := true

	while idx < tokens.size():
		if expect_operand:
			var operand_result := _parse_operand(tokens, idx, line_number)
			if operand_result.error != null:
				errors.append(operand_result.error)
				return {"operands": operands, "errors": errors}
			operands.append(operand_result.operand)
			idx = operand_result.next_idx
			expect_operand = false
		else:
			if _is_token(tokens, idx, "COMMA"):
				idx += 1
				expect_operand = true
			else:
				errors.append(_make_error(line_number, tokens[idx].column, "Expected ',' between operands."))
				return {"operands": operands, "errors": errors}

	if expect_operand and not operands.is_empty():
		var col = tokens[tokens.size() - 1].column
		errors.append(_make_error(line_number, col, "Trailing ',' without operand."))

	return {"operands": operands, "errors": errors}


func _parse_operand(tokens: Array, idx: int, line_number: int) -> Dictionary:
	if idx >= tokens.size():
		return {
			"operand": null,
			"next_idx": idx,
			"error": _make_error(line_number, 1, "Expected operand."),
		}

	var token: Dictionary = tokens[idx]
	var token_type: String = token.type
	var token_value := String(token.value)

	if token_type == "LBRACKET":
		if idx + 2 >= tokens.size():
			return {
				"operand": null,
				"next_idx": idx,
				"error": _make_error(line_number, token.column, "Incomplete indirect operand."),
			}

		var inner_token: Dictionary = tokens[idx + 1]
		var close_token: Dictionary = tokens[idx + 2]
		if close_token.type != "RBRACKET":
			return {
				"operand": null,
				"next_idx": idx,
				"error": _make_error(line_number, close_token.column, "Expected ']' to close indirect operand."),
			}

		if inner_token.type == "ID":
			var reg_name := String(inner_token.value).to_lower()
			if REGISTER_16.has(reg_name) or REGISTER_8.has(reg_name):
				return {
					"operand": {
						"kind": "indirect",
						"register": reg_name,
						"column": token.column,
					},
					"next_idx": idx + 3,
					"error": null,
				}

			# [label] => indirect immediate by label reference.
			return {
				"operand": {
					"kind": "indirect",
					"indirect_mode": "immediate_label",
					"value": String(inner_token.value),
					"column": token.column,
				},
				"next_idx": idx + 3,
				"error": null,
			}

		if inner_token.type == "NUMBER" or inner_token.type == "HEX_NUMBER" or inner_token.type == "BINARY_NUMBER":
			return {
				"operand": {
					"kind": "indirect",
					"indirect_mode": "immediate",
					"value": _parse_immediate(String(inner_token.value)),
					"raw": String(inner_token.value),
					"column": token.column,
				},
				"next_idx": idx + 3,
				"error": null,
			}

		return {
			"operand": null,
			"next_idx": idx,
			"error": _make_error(line_number, inner_token.column, "Indirect operand must be a register, label, or immediate value."),
		}

	if token_type == "ID":
		var text := token_value.to_lower()
		if REGISTER_16.has(text):
			return {
				"operand": {"kind": "reg16", "value": text, "column": token.column},
				"next_idx": idx + 1,
				"error": null,
			}
		if REGISTER_8.has(text):
			return {
				"operand": {"kind": "reg8", "value": text, "column": token.column},
				"next_idx": idx + 1,
				"error": null,
			}
		if text == "pc":
			return {
				"operand": {"kind": "regpc", "value": text, "column": token.column},
				"next_idx": idx + 1,
				"error": null,
			}
		return {
			"operand": {"kind": "label", "value": token_value, "column": token.column},
			"next_idx": idx + 1,
			"error": null,
		}

	if token_type == "NUMBER" or token_type == "HEX_NUMBER" or token_type == "BINARY_NUMBER":
		return {
			"operand": {
				"kind": "immediate",
				"value": _parse_immediate(token_value),
				"raw": token_value,
				"column": token.column,
			},
			"next_idx": idx + 1,
			"error": null,
		}

	if token_type == "STRING":
		return {
			"operand": {
				"kind": "string",
				"value": _decode_string_literal(token_value),
				"raw": token_value,
				"column": token.column,
			},
			"next_idx": idx + 1,
			"error": null,
		}

	return {
		"operand": null,
		"next_idx": idx,
		"error": _make_error(line_number, token.column, "Unexpected token '%s' in operand." % token_value),
	}


func _operand_kind_allowed(operand: Dictionary, allowed_kinds: Array) -> bool:
	if operand == null:
		return false
	for kind in allowed_kinds:
		if operand.kind == kind:
			return true
	return false


func _parse_immediate(text: String) -> int:
	if text.begins_with("0x") or text.begins_with("0X"):
		return text.hex_to_int()
	if text.begins_with("0b") or text.begins_with("0B"):
		var value := 0
		for i in range(2, text.length()):
			value = (value << 1) + (1 if text[i] == "1" else 0)
		return value
	return int(text)


func _decode_string_literal(raw: String) -> String:
	if raw.length() < 2:
		return raw

	var inner := raw.substr(1, raw.length() - 2)
	var out := ""
	var i := 0

	while i < inner.length():
		var c := inner[i]
		if c != "\\":
			out += c
			i += 1
			continue

		if i + 1 >= inner.length():
			out += "\\"
			break

		var esc := inner[i + 1]
		match esc:
			"n":
				out += "\n"
				i += 2
			"r":
				out += "\r"
				i += 2
			"\\":
				out += "\\"
				i += 2
			'"':
				out += '"'
				i += 2
			"x":
				if i + 3 < inner.length() and _is_hex_digit(inner[i + 2]) and _is_hex_digit(inner[i + 3]):
					var hex_text := inner.substr(i + 2, 2)
					out += "\\x" + hex_text
					i += 4
				else:
					out += "\\x"
					i += 2
			_:
				out += "\\" + esc
				i += 2

	return out


func _tokenize_line(line: String, line_number: int) -> Dictionary:
	var tokens: Array = []
	var errors: Array = []
	var i := 0

	while i < line.length():
		var c := line[i]
		var col := i + 1

		if c == " " or c == "\t":
			i += 1
			continue

		if c == ";":
			break

		if c == ":":
			tokens.append({"type": "COLON", "value": c, "column": col})
			i += 1
			continue

		if c == ",":
			tokens.append({"type": "COMMA", "value": c, "column": col})
			i += 1
			continue

		if c == "[":
			tokens.append({"type": "LBRACKET", "value": c, "column": col})
			i += 1
			continue

		if c == "]":
			tokens.append({"type": "RBRACKET", "value": c, "column": col})
			i += 1
			continue

		if c == '"':
			var start := i
			i += 1
			var escaped := false
			while i < line.length():
				var sc := line[i]
				if escaped:
					escaped = false
				elif sc == "\\":
					escaped = true
				elif sc == '"':
					i += 1
					break
				i += 1

			if i > line.length() or line[i - 1] != '"':
				errors.append(_make_error(line_number, col, "Unterminated string literal."))
				return {"tokens": tokens, "errors": errors}

			tokens.append({
				"type": "STRING",
				"value": line.substr(start, i - start),
				"column": col,
			})
			continue

		if c == ".":
			if i + 1 < line.length() and _is_id_start(line[i + 1]):
				var start_directive := i
				i += 1
				while i < line.length() and _is_id_char(line[i]):
					i += 1
				tokens.append({
					"type": "DIRECTIVE",
					"value": line.substr(start_directive, i - start_directive),
					"column": col,
				})
				continue
			errors.append(_make_error(line_number, col, "Invalid directive token."))
			return {"tokens": tokens, "errors": errors}

		if _is_digit(c):
			if c == "0" and i + 1 < line.length() and (line[i + 1] == "x" or line[i + 1] == "X"):
				var start_hex := i
				i += 2
				var has_hex_digits := false
				while i < line.length() and _is_hex_digit(line[i]):
					has_hex_digits = true
					i += 1
				if not has_hex_digits:
					errors.append(_make_error(line_number, col, "Invalid hexadecimal literal."))
					return {"tokens": tokens, "errors": errors}
				tokens.append({"type": "HEX_NUMBER", "value": line.substr(start_hex, i - start_hex), "column": col})
				continue

			if c == "0" and i + 1 < line.length() and (line[i + 1] == "b" or line[i + 1] == "B"):
				var start_bin := i
				i += 2
				var has_bin_digits := false
				while i < line.length() and (line[i] == "0" or line[i] == "1"):
					has_bin_digits = true
					i += 1
				if not has_bin_digits:
					errors.append(_make_error(line_number, col, "Invalid binary literal."))
					return {"tokens": tokens, "errors": errors}
				tokens.append({"type": "BINARY_NUMBER", "value": line.substr(start_bin, i - start_bin), "column": col})
				continue

			var start_number := i
			while i < line.length() and _is_digit(line[i]):
				i += 1
			tokens.append({"type": "NUMBER", "value": line.substr(start_number, i - start_number), "column": col})
			continue

		if _is_id_start(c):
			var start_id := i
			i += 1
			while i < line.length() and _is_id_char(line[i]):
				i += 1
			tokens.append({"type": "ID", "value": line.substr(start_id, i - start_id), "column": col})
			continue

		errors.append(_make_error(line_number, col, "Unexpected character '%s'." % c))
		return {"tokens": tokens, "errors": errors}

	return {"tokens": tokens, "errors": errors}


func _is_token(tokens: Array, idx: int, token_type: String) -> bool:
	return idx >= 0 and idx < tokens.size() and tokens[idx].type == token_type


func _is_id_start(c: String) -> bool:
	return (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or c == "_"


func _is_id_char(c: String) -> bool:
	return _is_id_start(c) or _is_digit(c)


func _is_digit(c: String) -> bool:
	return c >= "0" and c <= "9"


func _is_hex_digit(c: String) -> bool:
	return _is_digit(c) or (c >= "a" and c <= "f") or (c >= "A" and c <= "F")


func _make_error(line_number: int, column: int, message: String) -> Dictionary:
	return {
		"line": line_number,
		"column": column,
		"message": message,
	}
