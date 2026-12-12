extends Node3D

@onready var music: AudioStreamPlayer = $Music
@onready var shop_overlay: Control = $Knight/CanvasLayer/ShopOverlay
@onready var pause_overlay: Control = $PauseMenu/Overlay

func _ready() -> void:
	$Knight.died.connect(_on_knight_died)
	shop_overlay.visibility_changed.connect(_update_music_process_mode)
	pause_overlay.visibility_changed.connect(_update_music_process_mode)
	_update_music_process_mode()
	music.bus = &"Music"
	if music.stream:
		music.play()

func _update_music_process_mode() -> void:
	music.process_mode = (
		Node.PROCESS_MODE_ALWAYS
		if shop_overlay.visible and not pause_overlay.visible
		else Node.PROCESS_MODE_INHERIT
	)

func _on_knight_died() -> void:
	$PauseMenu.disable_pause()
	call_deferred("_show_game_over")

func _show_game_over() -> void:
	var error := get_tree().change_scene_to_file("res://Scenes/game_over.tscn")
	if error != OK:
		push_error("Could not open game over menu: %s" % error_string(error))
