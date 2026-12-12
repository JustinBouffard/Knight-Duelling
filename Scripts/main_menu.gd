extends Control

@onready var main_buttons: VBoxContainer = $Center/MainButtons
@onready var settings: VBoxContainer = $Center/Settings

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	$Music.bus = &"Music"
	if $Music.stream:
		$Music.play()
	$Center/MainButtons/Play.grab_focus()

func _on_play_pressed() -> void:
	UIAudio.change_scene("res://Scenes/main_game.tscn")

func _on_settings_pressed() -> void:
	if UIAudio.is_transitioning:
		return
	main_buttons.hide()
	settings.show()
	settings.get_node("Volume/Slider").grab_focus()

func _on_back_pressed() -> void:
	if UIAudio.is_transitioning:
		return
	settings.hide()
	main_buttons.show()
	$Center/MainButtons/Settings.grab_focus()

func _on_quit_pressed() -> void:
	UIAudio.quit_game()
