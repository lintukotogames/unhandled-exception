extends Node2D


func _ready() -> void:
	var autoloads = ProjectSettings.get_setting("autoload/*")
	print(autoloads)
	
