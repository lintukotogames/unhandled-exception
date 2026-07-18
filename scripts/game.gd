extends Control

var compiler: Compiler = Compiler.new()
@onready var code_editor: CodeEdit = %CodeEdit
@onready var memory_display: RichTextLabel = %MemoryRichTextLabel
@onready var start_address: LineEdit = %StartDisasmAddressLineEdit
@onready var disassembler_viewer: RichTextLabel = %DisasmRichTextLabel
@onready var console: ConsoleRichTextLabel = %ConsoleRichTextLabel
@onready var cpu: CPU = $CPU


func _ready() -> void:
	AudioManager.queue_music(preload("res://assets/audio/Code_Loop_1.mp3"))
	AudioManager.queue_music(preload("res://assets/audio/Retro_Code_Groove_1.mp3"))
	AudioManager.queue_music(preload("res://assets/audio/Code_Loop_2.mp3"))
	AudioManager.queue_music(preload("res://assets/audio/Retro_Code_Groove_2.mp3"))
	AudioManager.start_music();

	%CompileButton.pressed.connect(_on_compile_pressed)
	%RunButton.pressed.connect(_on_run_pressed)

	cpu.vm_state.memory_changed.connect(update_memory_display)
	cpu.disassembler.disassembly_changed.connect(update_disassembly_display)

	await get_tree().process_frame
	
	update_memory_display()
	update_disassembly_display()

func _on_compile_pressed() -> void:
	var code = code_editor.text
	var result = compiler.compile(code)
	if not result["ok"]:
		console.append_text_("Compilation failed: %s\n" % result["error"])
		cpu.vm_state.program_compiled = false
		return

	console.append_text_("Compilation successful. Program loaded into memory.\n")
	cpu.vm_state.program_compiled = true
	cpu.vm.load_program(result["bytes"], result["origin"])
	update_disassembly_display()


func _on_run_pressed() -> void:
	cpu.vm.run()


func update_memory_display() -> void:
	memory_display.text = "\n".join(cpu.vm_state._memory_repr)


func update_disassembly_display() -> void:
	disassembler_viewer.text = cpu.disassembler.disassemble_program(start_address.text.hex_to_int())
	# Calculate the first line to display based on the start address
	@warning_ignore("integer_division")
	var first_line: int = start_address.text.hex_to_int() / 4

	await disassembler_viewer.finished
	disassembler_viewer.scroll_to_line(first_line)
