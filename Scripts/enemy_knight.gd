extends CharacterBody3D

@export var movement_speed: float = 2.0
@export var movement_target: Node3D
var agent_active = false

@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D

func handle_hit(damage: float):
	$EnemyStateMachine.health -= damage

func _ready():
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
	if not agent_active:
		velocity = Vector3.ZERO
		return
	
	set_movement_target(movement_target.global_position)
	
	var current_agent_position = global_position
	var next_path_position = navigation_agent.get_next_path_position()
	look_at(Vector3(next_path_position.x, global_position.y, next_path_position.z), Vector3(0, 1, 0), true)
	velocity = current_agent_position.direction_to(next_path_position) * movement_speed
	print(velocity.length())
	# Gravity
	if not is_on_floor():
		velocity += get_gravity() * delta

	move_and_slide()


func set_movement_target(movement_target: Vector3):
	navigation_agent.set_target_position(movement_target)

func _on_pathfinding_set_new_target(new_target: Vector3):
	set_movement_target(new_target)
	movement_target.global_position = new_target


func _on_detection_area_body_entered(body: Node3D) -> void:
	if body.name == "Knight":
		agent_active = true
	

func _on_detection_area_body_exited(body: Node3D) -> void:
	if body.name == "Knight":
		agent_active = false
