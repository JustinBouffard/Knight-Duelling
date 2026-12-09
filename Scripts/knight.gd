extends CharacterBody3D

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
@onready var shop_panel: PanelContainer = $CanvasLayer/ShopPanel
@onready var shop_upgrade_list: VBoxContainer = $CanvasLayer/ShopPanel/ShopContent/ShopUpgradeList
@onready var camera_pivot: Node3D = $CameraPivot
@onready var blood: CPUParticles3D = $Blood

var shop_button_normal_style: StyleBoxFlat
var shop_button_hover_style: StyleBoxFlat
var shop_button_pressed_style: StyleBoxFlat
var shop_button_disabled_style: StyleBoxFlat
var shop_button_purchased_style: StyleBoxFlat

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

func _ready() -> void:
	slash_hitbox.monitoring = false
	slash_hitbox.body_entered.connect(_on_slash_hit)
	animation_tree.active = true
	shop_toggle.pressed.connect(_toggle_shop)
	_setup_shop_button_styles()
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
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V:
		_toggle_shop()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				camera.fov = clamp(camera.fov + 1, MIN_FOV, MAX_FOV)
			MOUSE_BUTTON_WHEEL_DOWN:
				camera.fov = clamp(camera.fov - 1, MIN_FOV, MAX_FOV)

func slash() -> void:
	can_slash = false
	is_slashing = true
	hit_bodies.clear()
	slash_hitbox.set_deferred("monitoring", true)

	await get_tree().create_timer(slash_duration).timeout
	slash_hitbox.set_deferred("monitoring", false)
	is_slashing = false

	await get_tree().create_timer(slash_cooldown).timeout
	can_slash = true

func _on_slash_hit(body: Node3D) -> void:
	if body == self or body in hit_bodies:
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
	shop_panel.visible = not shop_panel.visible
	if shop_panel.visible:
		input_enabled_before_shop = input_enabled
		input_enabled = false
		mouse_captured_before_shop = Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		camera_pivot.set("is_camera_captured", false)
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

func _build_shop() -> void:
	for category_key in SHOP_UPGRADES:
		var category := str(category_key)
		var category_label := Label.new()
		category_label.text = category
		category_label.add_theme_font_size_override("font_size", 22)
		shop_upgrade_list.add_child(category_label)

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
			price_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.2, 1.0))
			price_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
			price_label.add_theme_constant_override("outline_size", 2)
			row.add_child(price_label)
			category_prices.append(price_label)

		upgrade_buttons[category] = category_buttons
		upgrade_price_labels[category] = category_prices

func _setup_shop_button_styles() -> void:
	shop_button_normal_style = _make_shop_button_style(Color(0.12, 0.18, 0.14, 1.0))
	shop_button_hover_style = _make_shop_button_style(Color(0.1, 0.65, 0.2, 1.0))
	shop_button_pressed_style = _make_shop_button_style(Color(0.06, 0.45, 0.14, 1.0))
	shop_button_disabled_style = _make_shop_button_style(Color(0.18, 0.18, 0.18, 1.0))
	shop_button_purchased_style = _make_shop_button_style(Color(0.65, 0.12, 0.12, 1.0))

func _make_shop_button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	return style

func _style_shop_button(button: Button, purchased: bool) -> void:
	if purchased:
		button.add_theme_stylebox_override("normal", shop_button_purchased_style)
		button.add_theme_stylebox_override("hover", shop_button_purchased_style)
		button.add_theme_stylebox_override("pressed", shop_button_purchased_style)
		button.add_theme_stylebox_override("disabled", shop_button_purchased_style)
	else:
		button.add_theme_stylebox_override("normal", shop_button_normal_style)
		button.add_theme_stylebox_override("hover", shop_button_hover_style)
		button.add_theme_stylebox_override("pressed", shop_button_pressed_style)
		button.add_theme_stylebox_override("disabled", shop_button_disabled_style)

	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color.WHITE)

func _update_shop_ui() -> void:
	var squire_available := not get_tree().get_nodes_in_group("squire").is_empty()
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
			if purchased:
				button.text += " (PURCHASED)"
			var price_label: Label = category_prices[tier_index]
			price_label.text = "$%d" % int(upgrade["cost"])

			var can_buy := (
				tier_index == purchased_tier
				and loot_collected >= int(upgrade["cost"])
			)
			if category == "Squire loot speed" and not squire_available:
				can_buy = false
			button.disabled = not can_buy
			_style_shop_button(button, purchased)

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
			if squires.is_empty():
				_update_shop_ui()
				return
			squires[0].call("upgrade_loot_speed", float(upgrade["seconds"]))

	loot_collected -= cost
	upgrade_levels[category] = tier_index + 1
	_update_money_counter()

func _update_money_counter() -> void:
	money_label.text = "$%d" % loot_collected
	_update_shop_ui()

func add_loot(value: int) -> void:
	loot_collected += value
	_update_money_counter()
	print("Total loot: ", loot_collected)
