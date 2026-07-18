class_name ConsoleRichTextLabel
extends RichTextLabel

const BLINK_INTERVAL: float = 0.5
const CURSOR_COLOR: String = "ivory"

var _typing_sounds: Array[AudioStream] = [
	preload("res://assets/audio/tty_click_01.wav"),
	preload("res://assets/audio/tty_click_02.wav"),
	preload("res://assets/audio/tty_click_03.wav"),
	preload("res://assets/audio/tty_click_04.wav"),
]

var _cursor_blink_timer: Timer
var _cursor_visible: bool = true
var _bbcontent: String = ""


func _ready() -> void:
	_cursor_blink_timer = Timer.new()
	_cursor_blink_timer.wait_time = BLINK_INTERVAL
	_cursor_blink_timer.connect("timeout", _on_cursor_blink_timer_timeout)
	add_child(_cursor_blink_timer)
	_cursor_blink_timer.start()	

	bbcode_enabled = true
	_bbcontent = text


func slow_append(new_text: String, interval: float) -> void:
	_cursor_blink_timer.paused = true
	text = _bbcontent

	var i: int = 0
	while i < new_text.length():
		if new_text[i] == "[":
			# BBCode tag, append it all at once
			var tag_end: int = new_text.find("]", i)
			if tag_end != -1:
				var tag: String = new_text.substr(i, tag_end - i + 1)
				_bbcontent += tag
				i = tag_end + 1
				continue
		
		# Regular character, append it
		_bbcontent += new_text[i]
		i += 1

		text = _bbcontent + ("[color=%s]█[/color]" % CURSOR_COLOR)

		if interval > 0:
			var typing_sound: AudioStream = _typing_sounds[randi_range(0, _typing_sounds.size() - 1)]
			AudioManager.play_sound(typing_sound)
			await get_tree().create_timer(interval).timeout

	_cursor_visible = true
	_cursor_blink_timer.paused = false


func write(new_text: String) -> void:
	_cursor_blink_timer.paused = true

	text = _bbcontent

	# Escape BBCode special characters
	var escaped_text = new_text.replace("[", "[lb]").replace("]", "[rb]")
	_bbcontent += escaped_text

	if _cursor_visible:
		text = _bbcontent + ("[color=%s]█[/color]" % CURSOR_COLOR)
	else:
		text = _bbcontent + "\u200B"  # Zero-width space to prevent cursor from disappearing

	var typing_sound: AudioStream = _typing_sounds[randi_range(0, _typing_sounds.size() - 1)]
	AudioManager.play_sound(typing_sound)
	_cursor_blink_timer.paused = false


func append_text_(new_text: String) -> void:
	_cursor_blink_timer.paused = true
	text = _bbcontent

	_bbcontent += new_text

	if _cursor_visible:
		text = _bbcontent + ("[color=%s]█[/color]" % CURSOR_COLOR)
	else:
		text = _bbcontent + "\u200B"  # Zero-width space to prevent cursor from disappearing
	_cursor_blink_timer.paused = false


func clear_screen() -> void:
	text = ""
	_bbcontent = ""
	_cursor_visible = false


func _on_cursor_blink_timer_timeout() -> void:
	_cursor_visible = not _cursor_visible
	if _cursor_visible:
		text = _bbcontent + ("[color=%s]█[/color]" % CURSOR_COLOR)
	else:
		text = _bbcontent + "\u200B"  # Zero-width space to prevent cursor from disappearing
