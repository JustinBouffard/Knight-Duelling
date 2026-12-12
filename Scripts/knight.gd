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
const HEAL_COST := 15
const HEAL_FRACTION := 1.0 / 3.0
const HEAL_COOLDOWN := 40.0

const SHOP_UPGRADES := {
	"Damage": [
		{"cost": 20, "damage": 10},
		{"cost": 35, "damage": 10},
		{"cost": 50, "damage": 10},
	],
	"Movement speed": [
		{"cost": 15, "walk": 0.5, "run": 1.0},
		{"cost": 30, "walk": 0.5, "run": 1.0},
		{"cost": 45, "walk": 0.5, "run": 1.0},
	],
	"Squire loot speed": [
		{"cost": 15, "seconds": 0.2},
		{"cost": 30, "seconds": 0.2},
		{"cost": 45, "seconds": 0.2},
	],
}

@onready var animation_tree: AnimationTree = $AnimationTree
@onready var health_bar: ProgressBar = $CanvasLayer/HealthBar
@onready var money_label: Label = $CanvasLayer/MoneyLabel
@onready var shop_toggle: Button = $CanvasLayer/ShopToggle
@onready var shop_overlay: Control = $CanvasLayer/ShopOverlay
@onready var shop_balance: Label = $CanvasLayer/ShopOverlay/ShopPanel/ShopContent/ShopBalance
@onready var shop_upgrade_list: VBoxContainer = $CanvasLayer/ShopOverlay/ShopPanel/ShopContent/Scroll/ShopUpgradeList
@onready var heal_button: Button = $CanvasLayer/ShopOverlay/ShopPanel/ShopContent/Scroll/ShopUpgradeList/HealRow/HealButton
@onready var shop_close: Button = $CanvasLayer/ShopOverlay/ShopPanel/ShopContent/Footer/Close
@onready var heal_cooldown: Timer = $HealCooldown
@onready var boundary_warning: Label = $CanvasLayer/BoundaryWarning
@onready var boundary_warning_timer: Timer = $BoundaryWarningTimer
@onready var camera_pivot: Node3D = $CameraPivot
@onready var blood: CPUParticles3D = $Blood

var input_enabled := true
var input_enabled_before_shop := true
var mouse_captured_before_shop := false
var can_slash := true
var is_slashing := false
var hit_bodies: Array[Node3D] = []
var loot_collected := 0
var health := 100.0
var upgrade_levels := {
	"Damage": 0,
	"Movement speed": 0,
	"Squire loot speed": 0,
}
var upgrade_buttons: Dictionary = {}
var upgrade_price_labels: Dictionary = {}
var upgrade_category_labels: Dictionary = {}

func _ready() -> void:
	$SlashSound.bus = &"SFX"
	$HurtSound.bus = &"SFX"
	$LootSound.bus = &"SFX"
	$HealSound.bus = &"SFX"
	slash_hitbox.monitoring = false
	slash_hitbox.body_entered.connect(_on_slash_hit)
	animation_tree.active = true
	shop_toggle.pressed.connect(_toggle_shop)
	shop_close.pressed.connect(_toggle_shop)
	heal_button.pressed.connect(_purchase_heal)
	heal_cooldown.timeout.connect(_update_heal_button)
	_build_shop()
	_update_shop_ui()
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
	_update_shop_balance()
	_update_heal_button()

func _process(_delta: float) -> void:
	if shop_overlay.visible and not heal_cooldown.is_stopped():
		_update_heal_button()

func _physics_process(delta: float) -> void:
	if not input_enabled:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity += get_gravity() * delta
		_move_and_check_boundary()
		animate(false)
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

	_move_and_check_boundary()
	
	animate(is_running)

func _move_and_check_boundary() -> void:
	move_and_slide()
	for index in get_slide_collision_count():
		var collider := get_slide_collision(index).get_collider()
		if collider is Node and collider.is_in_group("world_boundary"):
			boundary_warning.show()
			boundary_warning_timer.start()
			break

func _unhandled_input(event: InputEvent) -> void:
	if shop_overlay.visible:
		return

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

func _toggle_shop() -> void:
	if health <= 0.0 or (not shop_overlay.visible and get_tree().paused):
		return
	shop_overlay.visible = not shop_overlay.visible
	if shop_overlay.visible:
		input_enabled_before_shop = input_enabled
		input_enabled = false
		velocity.x = 0.0
		velocity.z = 0.0
		if is_slashing:
			is_slashing = false
			slash_hitbox.set_deferred("monitoring", false)
		mouse_captured_before_shop = Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		camera_pivot.set("is_camera_captured", false)
		shop_close.grab_focus()
	else:
		input_enabled = input_enabled_before_shop
		Input.set_mouse_mode(
			Input.MOUSE_MODE_CAPTURED
			if mouse_captured_before_shop
			else Input.MOUSE_MODE_VISIBLE
		)
		camera_pivot.set("is_camera_captured", mouse_captured_before_shop)
		mouse_captured_before_shop = false

	_update_shop_ui()

func _purchase_heal() -> void:
	if health <= 0.0 or health >= max_health or loot_collected < HEAL_COST or not heal_cooldown.is_stopped():
		return
	loot_collected -= HEAL_COST
	health = minf(max_health, health + max_health * HEAL_FRACTION)
	heal_cooldown.start(HEAL_COOLDOWN)
	_update_health_bar()
	_update_money_counter()
	if $HealSound.stream:
		$HealSound.play()

func _update_heal_button() -> void:
	if not heal_cooldown.is_stopped():
		heal_button.text = "HEAL - READY IN %ds" % ceili(heal_cooldown.time_left)
	elif health >= max_health:
		heal_button.text = "HEAL - HEALTH FULL"
	else:
		heal_button.text = "HEAL +1/3 HEALTH"
	heal_button.disabled = (
		health <= 0.0 or health >= max_health
		or loot_collected < HEAL_COST or not heal_cooldown.is_stopped()
	)

func _update_shop_balance() -> void:
	shop_balance.text = "GOLD: $%d  |  HEALTH: %s / %s" % [
		loot_collected, snappedf(health, 0.1), snappedf(max_health, 0.1)
	]

func _build_shop() -> void:
	for category_key in SHOP_UPGRADES:
		var category := str(category_key)
		var category_label := Label.new()
		category_label.text = category
		category_label.add_theme_font_size_override("font_size", 22)
		shop_upgrade_list.add_child(category_label)
		upgrade_category_labels[category] = category_label

		var category_buttons: Array[Button] = []
		var category_prices: Array[Label] = []
		for tier_index in range(SHOP_UPGRADES[category].size()):
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 16)
			shop_upgrade_list.add_child(row)

			var button := Button.new()
			button.custom_minimum_size = Vector2(0, 46)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.add_theme_font_size_override("font_size", 18)
			button.pressed.connect(_purchase_upgrade.bind(category, tier_index))
			row.add_child(button)
			category_buttons.append(button)

			var price_label := Label.new()
			price_label.custom_minimum_size = Vector2(100, 0)
			price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			price_label.add_theme_font_size_override("font_size", 20)
			row.add_child(price_label)
			category_prices.append(price_label)

		upgrade_buttons[category] = category_buttons
		upgrade_price_labels[category] = category_prices

func _update_shop_ui() -> void:
	_update_shop_balance()
	_update_heal_button()
	var squires := get_tree().get_nodes_in_group("squire")
	var squire_available := not squires.is_empty() and not squires[0].is_queued_for_deletion()
	var squire_can_upgrade := (
		squire_available
		and bool(squires[0].call("can_upgrade_loot_speed"))
	)
	var squire_label: Label = upgrade_category_labels["Squire loot speed"]
	squire_label.text = "Squire loot speed"
	if not squire_available:
		squire_label.text += " - SQUIRE REQUIRED"
	elif not squire_can_upgrade:
		squire_label.text += " - LIMIT REACHED"
	for category_key in SHOP_UPGRADES:
		var category := str(category_key)
		var purchased_tier := int(upgrade_levels[category])
		var category_buttons: Array = upgrade_buttons[category]
		var category_prices: Array = upgrade_price_labels[category]
		for tier_index in range(category_buttons.size()):
			var upgrade: Dictionary = SHOP_UPGRADES[category][tier_index]
			var button: Button = category_buttons[tier_index]
			var purchased := tier_index < purchased_tier
			button.text = _get_upgrade_text(category, tier_index, upgrade)
			var price_label: Label = category_prices[tier_index]
			price_label.text = "OWNED" if purchased else "$%d" % int(upgrade["cost"])

			var can_buy := (
				tier_index == purchased_tier
				and loot_collected >= int(upgrade["cost"])
			)
			if category == "Squire loot speed" and not squire_can_upgrade:
				can_buy = false
			button.disabled = not can_buy
			if purchased:
				button.add_theme_color_override("font_disabled_color", Color(0.8, 0.69, 0.49, 1.0))
			else:
				button.remove_theme_color_override("font_disabled_color")

func _get_upgrade_text(category: String, tier_index: int, upgrade: Dictionary) -> String:
	var effect := ""
	match category:
		"Damage":
			effect = "+%d damage" % int(upgrade["damage"])
		"Movement speed":
			effect = "+%.1f walk / +%.1f run" % [
				float(upgrade["walk"]),
				float(upgrade["run"]),
			]
		"Squire loot speed":
			effect = "-%.1fs looting" % float(upgrade["seconds"])

	return "Tier %d: %s" % [
		tier_index + 1,
		effect,
	]

func _purchase_upgrade(category: String, tier_index: int) -> void:
	if not SHOP_UPGRADES.has(category) or tier_index != int(upgrade_levels[category]):
		return

	var upgrade: Dictionary = SHOP_UPGRADES[category][tier_index]
	var cost := int(upgrade["cost"])
	if loot_collected < cost:
		return

	match category:
		"Damage":
			slash_damage += int(upgrade["damage"])
		"Movement speed":
			SPEED += float(upgrade["walk"])
			RUN_SPEED += float(upgrade["run"])
		"Squire loot speed":
			var squires := get_tree().get_nodes_in_group("squire")
			if squires.is_empty() or squires[0].is_queued_for_deletion():
				_update_shop_ui()
				return
			if not squires[0].has_method("upgrade_loot_speed"):
				push_error("Squire cannot upgrade loot speed.")
				return
			if not bool(squires[0].call("upgrade_loot_speed", float(upgrade["seconds"]))):
				_update_shop_ui()
				return

	loot_collected -= cost
	upgrade_levels[category] = tier_index + 1
	_update_money_counter()

func _update_money_counter() -> void:
	money_label.text = "$%d" % loot_collected
	_update_shop_ui()

func add_loot(value: int) -> void:
	loot_collected += value
	_update_money_counter()
	if value > 0 and $LootSound.stream:
		$LootSound.play()
	print("Total loot: ", loot_collected)
