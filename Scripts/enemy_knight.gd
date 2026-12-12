extends CharacterBody3D

@export var movement_speed: float = 10.0
@export var navigation_update_interval := 0.2
@onready var movement_target: Node3D = $"../../Knight"
var agent_active = false
var navigation_update_timer := 0.0

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D

@onready var state_machine: EnemyStateMachine = $EnemyStateMachine
@onready var health_bar_viewport: SubViewport = $HealthBarViewport
@onready var health_bar: ProgressBar = $HealthBarViewport/HealthBar
@onready var health_bar_sprite: Sprite3D = $HealthBarSprite
@export var loot_value: int = 10
var strong_color = Color("d7b612")
var fast_color = Color("000098")
var tank_color = Color("006200")
var boss_color = Color("000000")
var armor_material

func set_variant_color(variant: Dictionary) -> void:
	var speed_multiplier := float(variant.get("speed_multi", 1.0))
	var damage_multiplier := float(variant.get("damage_multi", 1.0))
	var health_multiplier := float(variant.get("health_multi", 1.0))
	var variant_color: Color

	if speed_multiplier > 1.5 and damage_multiplier > 1.5 and health_multiplier > 1.5:
		variant_color = boss_color
	elif speed_multiplier > 1.5:
		variant_color = fast_color
	elif damage_multiplier > 1.5:
		variant_color = strong_color
	elif health_multiplier > 1.5:
		variant_color = tank_color
	else:
		return

	var skeleton_path := "AuxScene/Node/Skeleton3D/"
	var body_armor := get_node(skeleton_path + "Body") as MeshInstance3D
	armor_material = _tinted_material(body_armor, variant_color)
	body_armor.set_surface_override_material(0, armor_material)

	var lower_armor := get_node(skeleton_path + "Lower_Armor") as MeshInstance3D
	lower_armor.set_surface_override_material(0, _tinted_material(lower_armor, variant_color))
	


func _tinted_material(mesh: MeshInstance3D, tint: Color) -> StandardMaterial3D:
	var base_material := mesh.get_active_material(0) as StandardMaterial3D
	if base_material == null:
		push_error("Enemy armor surface must use a StandardMaterial3D.")
		return null

	var tinted := base_material.duplicate() as StandardMaterial3D
	tinted.albedo_color = tint
	return tinted

func take_damage(damage: float):
	if damage > 0.0 and state_machine.health > 0.0 and not state_machine.state is Dead:
		state_machine.health -= damage
		health_bar.value = state_machine.health
		health_bar_sprite.visible = state_machine.health > 0.0
		print("enemy -", damage, "hp")
		$Blood.emitting = true
		if state_machine.health <= 0.0:
			EnemyManager.kill()
		if state_machine.health > 0.0 and $HurtSound.stream:
			$HurtSound.play()

func _ready():
	$AttackSound.bus = &"SFX"
	$HurtSound.bus = &"SFX"
	$DeathSound.bus = &"SFX"
	health_bar_sprite.texture = health_bar_viewport.get_texture()
	health_bar.value = state_machine.health
	health_bar_sprite.visible = state_machine.health > 0.0

	# These values need to be adjusted for the actor's speed
	# and the navigation layout.
	navigation_agent.path_desired_distance = 1.0
	navigation_agent.target_desired_distance = 2.0
	
	# Make sure to not await during _ready.
	actor_setup.call_deferred()

func actor_setup():
	# Wait for the first physics frame so the NavigationServer can sync.
	await get_tree().physics_frame

	# Now that the navigation map is no longer empty, set the movement target.
	if agent_active:
		set_movement_target(movement_target.global_position)

func _physics_process(delta):
	if agent_active:
		navigation_update_timer -= delta
		if navigation_update_timer <= 0.0:
			set_movement_target(movement_target.global_position)
			navigation_update_timer = navigation_update_interval

	if not is_on_floor():
		velocity += get_gravity() * delta

	velocity.x = 0.0
	velocity.z = 0.0
	if agent_active and not navigation_agent.is_navigation_finished():
		var direction := navigation_agent.get_next_path_position() - global_position
		direction.y = 0.0
		if direction.length_squared() > 0.0001:
			direction = direction.normalized()
			look_at(global_position + direction, Vector3.UP, true)
			velocity.x = direction.x * movement_speed
			velocity.z = direction.z * movement_speed

	move_and_slide()


func set_movement_target(movement_target: Vector3):
	navigation_agent.set_target_position(movement_target)

func _on_pathfinding_set_new_target(new_target: Vector3):
	set_movement_target(new_target)
	movement_target.global_position = new_target

func collect_loot() -> int:
	if not state_machine.loot_available or state_machine.loot_collected:
		return 0

	state_machine.loot_collected = true
	state_machine.loot_available = false

	remove_from_group("loot")
	

	return loot_value


func _on_detection_area_body_entered(body: Node3D) -> void:
	if body.name == "Knight" and state_machine.health > 0.0:
		agent_active = true
		navigation_update_timer = 0.0
	

func _on_detection_area_body_exited(body: Node3D) -> void:
	if body.name == "Knight":
		agent_active = false


func _on_attack_area_body_entered(body: Node3D) -> void:
	if body.name != "Knight":
		return

	if state_machine.state is EnemyIdle:
		state_machine.transition_to("Chasing")
	elif state_machine.state is Chasing:
		state_machine.transition_to("Attacking")
