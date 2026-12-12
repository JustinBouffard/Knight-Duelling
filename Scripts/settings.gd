extends VBoxContainer

signal back_pressed

const SETTINGS_PATH := "user://settings.cfg"

@onready var volume_slider: HSlider = $Volume/Slider
@onready var music_slider: HSlider = $MusicVolume/Slider
@onready var sfx_slider: HSlider = $SFXVolume/Slider
@onready var fullscreen_button: CheckButton = $Fullscreen

func _ready() -> void:
	var config := ConfigFile.new()
	var error := config.load(SETTINGS_PATH)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_error("Could not load settings: %s" % error_string(error))
	volume_slider.set_value_no_signal(clampf(float(config.get_value("audio", "master_volume", 1.0)), 0.0, 1.0))
	music_slider.set_value_no_signal(clampf(float(config.get_value("audio", "music_volume", 1.0)), 0.0, 1.0))
	sfx_slider.set_value_no_signal(clampf(float(config.get_value("audio", "sfx_volume", 1.0)), 0.0, 1.0))
	fullscreen_button.set_pressed_no_signal(bool(config.get_value("display", "fullscreen", false)))
	_apply_settings()

func _apply_settings() -> void:
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Master"), volume_slider.value)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Music"), music_slider.value)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("SFX"), sfx_slider.value)
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_button.button_pressed
		else DisplayServer.WINDOW_MODE_WINDOWED
	)

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", volume_slider.value)
	config.set_value("audio", "music_volume", music_slider.value)
	config.set_value("audio", "sfx_volume", sfx_slider.value)
	config.set_value("display", "fullscreen", fullscreen_button.button_pressed)
	var error := config.save(SETTINGS_PATH)
	if error != OK:
		push_error("Could not save settings: %s" % error_string(error))

func _on_setting_changed(_value: Variant) -> void:
	_apply_settings()
	_save_settings()

func _on_back_pressed() -> void:
	back_pressed.emit()
