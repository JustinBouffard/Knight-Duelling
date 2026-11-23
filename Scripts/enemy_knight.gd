extends CharacterBody3D

@export var movement_speed: float = 2.0
@export var movement_target: Node3D

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D

@onready var state_machine: EnemyStateMachine = $EnemyStateMachine
@export var loot_value: int = 10

func handle_hit(damage: float):
	$EnemyStateMachine.health -= damage

func _ready():
	# These values need to be adjusted for the actor's speed
	# and the navigation layout.
	navigation_agent.path_desired_distance = 0.5
	navigation_agent.target_desired_distance = 0.5

	# Make sure to not await during _ready.
	actor_setup.call_deferred()

func actor_setup():
	# Wait for the first physics frame so the NavigationServer can sync.
	await get_tree().physics_frame

	# Now that the navigation map is no longer empty, set the movement target.
	#set_movement_target(movement_target.global_position)


func _physics_process(delta):
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
		
	if navigation_agent.is_navigation_finished():
		return

	var current_agent_position: Vector3 = global_position
	var next_path_position: Vector3 = navigation_agent.get_next_path_position()

	velocity = current_agent_position.direction_to(next_path_position) * movement_speed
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

	print("Loot collected: ", loot_value)

	queue_free()

	return loot_value
