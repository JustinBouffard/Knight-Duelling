extends CanvasLayer

@onready var overlay: Control = $Overlay
@onready var buttons: VBoxContainer = $Overlay/Center/Buttons
@onready var settings: VBoxContainer = $Overlay/Center/Settings

var previous_mouse_mode := Input.MOUSE_MODE_VISIBLE
var pause_enabled := true

func _ready() -> void:
	$Music.bus = &"Music"

func _input(event: InputEvent) -> void:
	if not pause_enabled or not event.is_action_pressed("ui_cancel") or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if UIAudio.is_transitioning:
		return
	if not get_tree().paused:
		_pause()
	elif settings.visible:
		_on_settings_back()
	else:
		_resume()

func _pause() -> void:
	previous_mouse_mode = Input.get_mouse_mode()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true
	overlay.show()
	$Hint.hide()
	if $Music.stream:
		$Music.play()
	$Overlay/Center/Buttons/Resume.grab_focus()

func _resume() -> void:
	overlay.hide()
	$Hint.show()
	$Music.stop()
	get_tree().paused = false
	Input.set_mouse_mode(previous_mouse_mode)

func disable_pause() -> void:
	pause_enabled = false

func _on_resume_pressed() -> void:
	if UIAudio.is_transitioning:
		return
	_resume()

func _on_settings_pressed() -> void:
	if UIAudio.is_transitioning:
		return
	buttons.hide()
	settings.show()
	settings.get_node("Volume/Slider").grab_focus()

func _on_settings_back() -> void:
	if UIAudio.is_transitioning:
		return
	settings.hide()
	buttons.show()
	$Overlay/Center/Buttons/Settings.grab_focus()

func _on_main_menu_pressed() -> void:
	UIAudio.change_scene("res://Scenes/main_menu.tscn")
