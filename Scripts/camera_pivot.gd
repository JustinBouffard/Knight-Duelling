extends Node3D

@export var mouse_sensitivity := 0.01
@export var parent_character: CharacterBody3D

var yaw := 0.0
var pitch := -20.0
var target_yaw := 0.0
var target_pitch := 0.0
var is_camera_captured := false
@export var camera_smoothing := 18.0

func _ready() -> void:
	yaw = rotation.y
	pitch = $SpringArm3D.rotation.x
	target_yaw = yaw
	target_pitch = pitch
	$SpringArm3D.add_excluded_object(parent_character.get_rid())

func _process(delta: float) -> void:
	yaw = lerp_angle(yaw, target_yaw, 1.0 - exp(-camera_smoothing * delta))
	pitch = lerpf(pitch, target_pitch, 1.0 - exp(-camera_smoothing * delta))
	rotation.y = yaw
	$SpringArm3D.rotation.x = pitch

func _unhandled_input(event):
	if event.is_action_pressed("attack"):
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		is_camera_captured = true

	elif event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		is_camera_captured = false

	if event is InputEventMouseMotion and is_camera_captured:
		target_yaw -= event.relative.x * mouse_sensitivity

		target_pitch -= event.relative.y * mouse_sensitivity

		target_pitch = clamp(
			target_pitch,
			deg_to_rad(-80.0),
			deg_to_rad(60.0)
		)
