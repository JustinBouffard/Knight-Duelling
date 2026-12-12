extends Node3D

@onready var music: AudioStreamPlayer = $Music

func _enter_tree() -> void:
	EnemyManager.reset_run()

func _ready() -> void:
	$Knight.died.connect(_on_knight_died)
	EnemyManager.score_changed.connect(_update_score)
	_update_score(EnemyManager.kills)
	music.bus = &"Music"
	if music.stream:
		music.play()

func _update_score(score: int) -> void:
	$Knight/CanvasLayer/ScoreLabel.text = "KILLS: %d" % score

func _on_knight_died() -> void:
	$PauseMenu.disable_pause()
	call_deferred("_show_game_over")

func _show_game_over() -> void:
	var error := get_tree().change_scene_to_file("res://Scenes/game_over.tscn")
	if error != OK:
		push_error("Could not open game over menu: %s" % error_string(error))
