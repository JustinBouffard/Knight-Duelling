
extends CharacterBody3D

@export var knight: CharacterBody3D

@onready var model: Node3D = $Node
@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var animation_tree: AnimationTree = $AnimationTree


@export var WALK_SPEED := 3.0
@export var RUN_SPEED := 6.0

@export var FOLLOW_DISTANCE := 2.5

# Distance at which the squire starts running
@export var RUN_THRESHOLD := 7.0

@export var PICKUP_DISTANCE := 1.5

@export var ROTATION_SPEED := 8.0

@export var NAV_UPDATE_INTERVAL := 0.2

@export var LOOT_COLLECT_DURATION := 1.2


enum SquireState {
	FOLLOWING,
	RUNNING_TO_LOOT,
	COLLECTING,
	RETURNING
}

var current_state: SquireState = SquireState.FOLLOWING

var current_loot: Node3D = null

var collect_timer := 0.0
var navigation_timer := 0.0


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:

	navigation_agent.path_desired_distance = 0.5
	navigation_agent.target_desired_distance = 0.8

	animation_tree.active = true

	# Wait for navigation initialization.
	await get_tree().physics_frame


# ==================================================
# PHYSICS PROCESS
# ==================================================

func _physics_process(delta: float) -> void:

	if not is_instance_valid(knight):
		stop_horizontal_movement()
		apply_gravity(delta)
		move_and_slide()
		update_animations(false)
		return

	apply_gravity(delta)

	var is_running := false

	match current_state:

		SquireState.FOLLOWING:
			is_running = process_following(delta)

		SquireState.RUNNING_TO_LOOT:
			is_running = process_running_to_loot(delta)

		SquireState.COLLECTING:
			process_collecting(delta)

		SquireState.RETURNING:
			is_running = process_returning(delta)

	move_and_slide()

	update_animations(is_running)


func apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta


# ==================================================
# FOLLOWING THE KNIGHT
# ==================================================

func process_following(delta: float) -> bool:

	# Check for available loot.
	var closest_loot := find_closest_loot()

	if closest_loot != null:

		current_loot = closest_loot
		current_state = SquireState.RUNNING_TO_LOOT
		navigation_timer = 0.0

		return process_running_to_loot(delta)

	var target_position := get_follow_position()

	var distance_to_knight := global_position.distance_to(
		knight.global_position
	)

	var should_run := distance_to_knight > RUN_THRESHOLD

	var speed := RUN_SPEED if should_run else WALK_SPEED

	# Stop when the desired following position is reached.
	if global_position.distance_to(target_position) <= 1.0:

		stop_horizontal_movement()
		return false

	navigate_to(target_position, speed, delta)

	return should_run


# ==================================================
# RUNNING TO LOOT
# ==================================================

func process_running_to_loot(delta: float) -> bool:

	if not is_instance_valid(current_loot):
		current_loot = null
		current_state = SquireState.FOLLOWING
		return false

	var distance := global_position.distance_to(
		current_loot.global_position
	)

	# Reached the enemy corpse.
	if distance <= PICKUP_DISTANCE:

		stop_horizontal_movement()

		current_state = SquireState.COLLECTING
		collect_timer = 0.0

		return false

	navigate_to(current_loot.global_position, RUN_SPEED, delta)

	return true


# ==================================================
# COLLECTING LOOT
# ==================================================

func process_collecting(delta: float) -> void:

	stop_horizontal_movement()

	collect_timer += delta

	# Wait for the collection duration.
	if collect_timer < LOOT_COLLECT_DURATION:
		return

	# Collect the loot from the enemy.
	if is_instance_valid(current_loot):

		if current_loot.has_method("collect_loot"):

			var value: int = current_loot.collect_loot()

			# Transfer the loot to the knight.
			if knight.has_method("add_loot"):
				knight.add_loot(value)
			else:
				print("Collected loot: ", value)

	current_loot = null

	# Check whether there are other enemies to loot.
	var next_loot := find_closest_loot()

	if next_loot != null:

		current_loot = next_loot
		current_state = SquireState.RUNNING_TO_LOOT

	else:

		current_state = SquireState.RETURNING

	navigation_timer = 0.0


# ==================================================
# RETURNING TO THE KNIGHT
# ==================================================

func process_returning(delta: float) -> bool:

	# Check for newly defeated enemies.
	var next_loot := find_closest_loot()

	if next_loot != null:

		current_loot = next_loot
		current_state = SquireState.RUNNING_TO_LOOT
		navigation_timer = 0.0

		return process_running_to_loot(delta)

	var target_position := get_follow_position()

	var distance_to_knight := global_position.distance_to(
		knight.global_position
	)

	# Reached the knight.
	if distance_to_knight <= FOLLOW_DISTANCE + 0.5:

		current_state = SquireState.FOLLOWING
		stop_horizontal_movement()

		return false

	navigate_to(target_position, RUN_SPEED, delta)

	return true


# ==================================================
# NAVIGATION
# ==================================================

func navigate_to(
	target: Vector3,
	speed: float,
	delta: float
) -> void:

	navigation_timer -= delta

	# Periodically update the navigation destination.
	if navigation_timer <= 0.0:

		navigation_agent.target_position = target
		navigation_timer = NAV_UPDATE_INTERVAL

	# Get the next position along the navigation path.
	if navigation_agent.is_navigation_finished():

		stop_horizontal_movement()
		return

	var next_position := navigation_agent.get_next_path_position()

	var direction := next_position - global_position

	direction.y = 0.0
	direction = direction.normalized()

	if direction.length() > 0.01:

		velocity.x = direction.x * speed
		velocity.z = direction.z * speed

		# Rotate toward movement direction.
		model.rotation.y = lerp_angle(
			model.rotation.y,
			atan2(direction.x, direction.z),
			ROTATION_SPEED * delta
		)

	else:

		stop_horizontal_movement()


func stop_horizontal_movement() -> void:

	velocity.x = move_toward(
		velocity.x,
		0.0,
		RUN_SPEED
	)

	velocity.z = move_toward(
		velocity.z,
		0.0,
		RUN_SPEED
	)


# ==================================================
# FOLLOW POSITION
# ==================================================

func get_follow_position() -> Vector3:

	var forward := Vector3(
		knight.velocity.x,
		0.0,
		knight.velocity.z
	)

	# If the knight is standing still,
	# use his facing direction.
	if forward.length() < 0.1:

		forward = -knight.global_transform.basis.z

	forward.y = 0.0
	forward = forward.normalized()

	if forward.length() < 0.01:
		forward = Vector3.FORWARD

	# Position behind the knight.
	return knight.global_position - forward * FOLLOW_DISTANCE


# ==================================================
# LOOT DETECTION
# ==================================================

func find_closest_loot() -> Node3D:

	var closest: Node3D = null
	var closest_distance := INF

	var loot_objects := get_tree().get_nodes_in_group("loot")

	for loot in loot_objects:

		if not is_instance_valid(loot):
			continue

		if not loot is Node3D:
			continue

		if loot.is_queued_for_deletion():
			continue

		var distance := global_position.distance_to(
			loot.global_position
		)

		# Select the closest available enemy.
		if distance < closest_distance:

			closest_distance = distance
			closest = loot

	return closest


# ==================================================
# ANIMATIONS
# ==================================================

func update_animations(is_running: bool) -> void:

	var moving := Vector2(
		velocity.x,
		velocity.z
	).length() > 0.1

	var is_looting := current_state == SquireState.COLLECTING

	var is_idle := not moving and not is_looting
	var is_walking := moving and not is_running and not is_looting
	var is_actually_running := moving and is_running and not is_looting

	animation_tree["parameters/conditions/is_idle"] = is_idle

	animation_tree["parameters/conditions/is_walking"] = is_walking

	animation_tree["parameters/conditions/is_running"] = is_actually_running

	animation_tree["parameters/conditions/is_looting"] = is_looting
