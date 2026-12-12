extends CharacterBody3D

signal died

@export var camera: Camera3D
@export var player_model: Node3D
@export var slash_hitbox: Area3D
@export var SPEED := 5.0
@export var RUN_SPEED := 15.0
@export var rotation_speed := 10.0
@export var slash_damage := 35
@export var slash_duration := 0.3
@export var slash_cooldown := 0.5
@export var max_health := 100.0
@export var movement_deadzone := 0.15
@export var facing_deadzone := 2.0
@export var stop_deceleration := 25.0

const MIN_FOV := 25.0
const MAX_FOV := 150.0

@onready var animation_tree: AnimationTree = $AnimationTree
@onready var health_bar: ProgressBar = $CanvasLayer/HealthBar
@onready var money_label: Label = $CanvasLayer/MoneyLabel
@onready var blood: CPUParticles3D = $Blood

var input_enabled := true
var can_slash := true
var is_slashing := false
var hit_bodies: Array[Node3D] = []
var loot_collected := 0
var health := 100.0

func _ready() -> void:
	$SlashSound.bus = &"SFX"
	$HurtSound.bus = &"SFX"
	$LootSound.bus = &"SFX"
	slash_hitbox.monitoring = false
	slash_hitbox.body_entered.connect(_on_slash_hit)
	animation_tree.active = true
	health = max_health
	health_bar.max_value = max_health
	_update_health_bar()

func handle_hit(damage: float) -> void:
	if damage <= 0.0 or health <= 0.0:
		return

	health = maxf(health - damage, 0.0)
	_update_health_bar()
	blood.restart()
	if health <= 0.0:
		input_enabled = false
		can_slash = false
		is_slashing = false
		velocity = Vector3.ZERO
		slash_hitbox.set_deferred("monitoring", false)
		died.emit()
	elif $HurtSound.stream:
		$HurtSound.play()

func _update_health_bar() -> void:
	health_bar.value = health

func _physics_process(delta: float) -> void:
	if not input_enabled:
		return

	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("attack") and can_slash and is_on_floor():
		slash()

	var is_running := false
	if is_slashing:
		var camera_forward := -camera.global_transform.basis.z
		camera_forward.y = 0.0
		if camera_forward.length_squared() > 0.0001:
			var target_facing := atan2(camera_forward.x, camera_forward.z)
			player_model.rotation.y = lerp_angle(
				player_model.rotation.y,
				target_facing,
				1.0 - exp(-rotation_speed * delta)
			)
		velocity.x = 0
		velocity.z = 0
	else:
		var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		var direction := Vector3.ZERO

		if input_dir.length() > movement_deadzone:
			var camera_forward := -camera.global_transform.basis.z
			var camera_right := camera.global_transform.basis.x
			camera_forward.y = 0
			camera_right.y = 0

			if camera_forward.length_squared() > 0.0001:
				camera_forward = camera_forward.normalized()
			if camera_right.length_squared() > 0.0001:
				camera_right = camera_right.normalized()

			direction = (
				camera_right * input_dir.x
				+ camera_forward * -input_dir.y
			)
			if direction.length_squared() > 0.0001:
				direction = direction.normalized()
			else:
				direction = Vector3.ZERO

		if direction:
			is_running = Input.is_action_pressed("run")
			var current_speed := RUN_SPEED if is_running else SPEED
			velocity.x = direction.x * current_speed
			velocity.z = direction.z * current_speed
			var target_facing := atan2(direction.x, direction.z)
			var facing_difference := angle_difference(
				player_model.rotation.y,
				target_facing
			)
			if abs(facing_difference) > deg_to_rad(facing_deadzone):
				player_model.rotation.y = lerp_angle(
					player_model.rotation.y,
					target_facing,
					1.0 - exp(-rotation_speed * delta)
				)
		else:
			velocity.x = move_toward(velocity.x, 0, stop_deceleration * delta)
			velocity.z = move_toward(velocity.z, 0, stop_deceleration * delta)

	move_and_slide()
	
	animate(is_running)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				camera.fov = clamp(camera.fov + 1, MIN_FOV, MAX_FOV)
			MOUSE_BUTTON_WHEEL_DOWN:
				camera.fov = clamp(camera.fov - 1, MIN_FOV, MAX_FOV)

func slash() -> void:
	if $SlashSound.stream:
		$SlashSound.play()
	can_slash = false
	is_slashing = true
	hit_bodies.clear()
	slash_hitbox.set_deferred("monitoring", true)

	await get_tree().create_timer(slash_duration, false).timeout
	slash_hitbox.set_deferred("monitoring", false)
	is_slashing = false

	await get_tree().create_timer(slash_cooldown, false).timeout
	can_slash = true

func _on_slash_hit(body: Node3D) -> void:
	if health <= 0.0 or body == self or body in hit_bodies:
		return
	hit_bodies.append(body)
	if body.has_method("take_damage"):
		body.take_damage(slash_damage)

func animate(is_running: bool) -> void:
	var on_floor := is_on_floor()
	var moving := Vector2(velocity.x, velocity.z).length() >= 0.05

	var can_move := on_floor and moving and not is_slashing
	var is_idle := on_floor and not moving and not is_slashing
	var is_running_now := can_move and is_running
	var is_walking_now := can_move and not is_running
	
	animation_tree["parameters/conditions/is_idle"] = false
	animation_tree["parameters/conditions/is_running"] = false
	animation_tree["parameters/conditions/is_walking"] = false
	animation_tree["parameters/conditions/is_slashing"] = false

	animation_tree["parameters/conditions/is_idle"] = is_idle
	animation_tree["parameters/conditions/is_running"] = is_running_now
	animation_tree["parameters/conditions/is_walking"] = is_walking_now
	animation_tree["parameters/conditions/is_slashing"] = is_slashing

func set_input_enabled(value: bool) -> void:
	input_enabled = value
	
func add_loot(value: int):
	loot_collected += value
	money_label.text = "$%d" % loot_collected
	if value > 0 and $LootSound.stream:
		$LootSound.play()
	print("Total loot: ", loot_collected)
