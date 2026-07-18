extends Control

@onready var game_scene := preload("res://scenes/game.tscn")

@onready var lintukoto_logo := %LintukotoLogo
@onready var unhandled_exception_logo := %UnhandledExceptionLogo
@onready var lintukoto_chirp_audio := $LogoAudioPlayer
@onready var loading_audio_player := $LoadingAudioPlayer
@onready var loading_text := %LoadingText

func _ready() -> void:
	if not OS.has_feature("dev-mode"):
		lintukoto_logo.self_modulate.a = 0
		unhandled_exception_logo.self_modulate.a = 0
		await get_tree().create_timer(2.0).timeout
		lintukoto_chirp_audio.play()
		await create_tween().tween_property(lintukoto_logo, "self_modulate", Color(1, 1, 1, 1), 1.0).finished
		await get_tree().create_timer(5.0).timeout
		var crossfade = create_tween()
		crossfade.tween_property(lintukoto_logo, "self_modulate", Color(1, 1, 1, 0), 0.6)
		crossfade.set_parallel(true)
		await crossfade.tween_property(unhandled_exception_logo, "self_modulate", Color(1, 1, 1, 1), 1.0).finished
		loading_audio_player.play()
		await get_tree().create_timer(2.0).timeout
		await create_tween().tween_property(loading_text, "self_modulate", Color(1, 1, 1, 1), 1.0).finished
		
		# Color(255, 191, 173, 200)
		var loading_pulse = create_tween()
		loading_pulse.set_trans(Tween.TRANS_SINE)
		loading_pulse.tween_property(loading_text, "theme_override_colors/font_color", Color.from_rgba8(255, 192, 173, 100), 1.5)
		loading_pulse.tween_property(loading_text, "theme_override_colors/font_color", Color.from_rgba8(255, 192, 173, 200), 1.5)
		loading_pulse.set_loops()
		loading_pulse.play()
		
		await loading_audio_player.finished
		await create_tween().tween_property(loading_text, "self_modulate", Color(1, 1, 1, 0), 0.3).finished
		await create_tween().tween_property(unhandled_exception_logo, "self_modulate", Color(1, 1, 1, 0), 0.6).finished
		await get_tree().create_timer(3.0).timeout

	to_main_game.call_deferred()

func to_main_game() -> void:
	get_tree().change_scene_to_packed(game_scene)
