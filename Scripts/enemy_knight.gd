extends CharacterBody3D

@export var movement_speed: float = 2.0
@export var movement_target: Node3D

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D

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
	set_movement_target(movement_target.global_position)


func _physics_process(delta):
	if navigation_agent.is_navigation_finished():
		velocity.x = 0
		velocity.z = 0
		return

	var next_path_position = navigation_agent.get_next_path_position()

	var direction = next_path_position - global_position

	# Ignore the navigation mesh's Y position.
	direction.y = 0

	# Don't normalize a zero-length direction.
	if direction.length_squared() < 0.001:
		velocity.x = 0
		velocity.z = 0
	else:
		direction = direction.normalized()
		velocity.x = direction.x * movement_speed
		velocity.z = direction.z * movement_speed

	# Gravity
	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	else:
		velocity.y = 0

	move_and_slide()

func set_movement_target(movement_target: Vector3):
	navigation_agent.set_target_position(movement_target)

func _on_pathfinding_set_new_target(new_target: Vector3):
	set_movement_target(new_target)
	movement_target.global_position = new_target
