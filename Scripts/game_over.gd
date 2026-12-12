extends Control

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	$Center/Buttons/Score.text = "KILLS: %d" % EnemyManager.kills
	$Center/Buttons/BestScore.text = "BEST: %d KILLS" % EnemyManager.best_score
	$Music.bus = &"Music"
	$DeathSound.bus = &"SFX"
	if $Music.stream:
		$Music.play()
	if $DeathSound.stream:
		$DeathSound.play()
	$Center/Buttons/Retry.grab_focus()

func _on_retry_pressed() -> void:
	UIAudio.change_scene("res://Scenes/main_game.tscn")

func _on_main_menu_pressed() -> void:
	UIAudio.change_scene("res://Scenes/main_menu.tscn")
