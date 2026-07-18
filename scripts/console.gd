class_name Console
extends IODevice

@export var console_label: ConsoleRichTextLabel

var _input_buffer: Array[int] = []
var _latched_input: Array[int] = []


func read(port: int) -> int:
	if port == 0:
		return 0 if _latched_input.is_empty() else _latched_input.pop_front() & 0xFF
	elif port == 1:
		if not _latched_input.is_empty():
			while not _latched_input.is_empty():
				_input_buffer.append(_latched_input.pop_front())
		return _input_buffer.size() & 0xFF
	return 0


func write(port: int, value: int) -> void:
	if port == 0:
		var ascii_output: String
		match value & 0xFF:
			9:
				ascii_output = "\t"
			10:
				ascii_output = "\n"	
			13:
				ascii_output = "\n"

		if value >= 32 and value <= 126:
			ascii_output = char(value & 0xFF)

		console_label.write(ascii_output)

	elif port == 1:
		console_label.clear_screen()
