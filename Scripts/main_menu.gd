extends Control

@onready var main_buttons: VBoxContainer = $Center/MainButtons
@onready var settings: VBoxContainer = $Center/Settings
@onready var instructions: PanelContainer = $Instructions
@onready var instructions_scroll: ScrollContainer = $Instructions/Content/Scroll

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	$Center/MainButtons/BestScore.text = "BEST: %d KILLS" % EnemyManager.best_score
	$Music.bus = &"Music"
	if $Music.stream:
		$Music.play()
	$Center/MainButtons/Play.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if instructions.visible and event.is_action_pressed("ui_cancel") and not event.is_echo():
		_on_instructions_back_pressed()
		get_viewport().set_input_as_handled()

func _on_play_pressed() -> void:
	UIAudio.change_scene("res://Scenes/main_game.tscn")

func _on_instructions_pressed() -> void:
	if UIAudio.is_transitioning:
		return
	main_buttons.hide()
	instructions.show()
	instructions_scroll.scroll_vertical = 0
	$Instructions/Content/Back.grab_focus()

func _on_instructions_back_pressed() -> void:
	if UIAudio.is_transitioning:
		return
	instructions.hide()
	main_buttons.show()
	$Center/MainButtons/Instructions.grab_focus()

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
