class_name CPU
extends Node

const MAX_MEMORY: int = 65536

@export var code_editor: CodeEdit
@export var console: Console
@export var disassembler_viewer: RichTextLabel
@export var memory_viewer: RichTextLabel

@onready var vm: BytecodeVM = $VirtualMachine
@onready var vm_state: VMState = $VirtualMachine/State
@onready var disassembler: Disassembler = $Disassembler
