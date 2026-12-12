extends Node3D

@onready var music: AudioStreamPlayer = $Music

func _ready() -> void:
	$Knight.died.connect(_on_knight_died)
	music.bus = &"Music"
	if music.stream:
		music.play()

func _on_knight_died() -> void:
	$PauseMenu.disable_pause()
	call_deferred("_show_game_over")

func _show_game_over() -> void:
	var error := get_tree().change_scene_to_file("res://Scenes/game_over.tscn")
	if error != OK:
		push_error("Could not open game over menu: %s" % error_string(error))
