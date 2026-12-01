@tool
extends Node3D

@export_tool_button("Regenerate")
var regenerate = _ready

@export var tree_scene: PackedScene
@export var rock_scene: PackedScene
@export var forest_radius: float = 20.0
@export var tree_count: int = 200
@export var rock_count: int = 300
const custom_seed = 1234567890

@export var noise_scale: float = 0.08
@export var density_threshold: float = 0.0

@export var enabled: bool = true

@export var tree_scale: float = 1.0
@export var rock_scale: float = 1.0


var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()


func _ready():
	setup_noise()
	generate_forest()


func setup_noise():
	if custom_seed == 0:
		noise.seed = randi()
	else:
		noise.seed = custom_seed
	noise.frequency = noise_scale
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	rng.seed = noise.seed
	print("Seed:", rng.seed)


func generate_forest():
	if not enabled:
		return 
		
	for child in get_children():
		child.queue_free()
	# Trees
	for i in tree_count:
		var position = random_position_in_circle()

		var noise_value = noise.get_noise_2d(
			position.x,
			position.y
		)
		if noise_value < density_threshold:
			continue

		var tree = tree_scene.instantiate()
		add_child(tree)

		tree.position = Vector3(
			position.x,
			0.0,
			position.y
		)

		# Slightly vary the trees
		var scale = rng.randf_range(0.8, 1.2) * tree_scale
		tree.scale = Vector3.ONE * scale

		tree.rotation.y = rng.randf() * TAU
	
	# Rocks
	for i in rock_count:
		var position = random_position_in_circle()

		var noise_value = noise.get_noise_2d(
			position.x,
			position.y
		)
		if noise_value < density_threshold:
			continue

		var rock = rock_scene.instantiate()
		add_child(rock)

		rock.position = Vector3(
			position.x,
			0.0,
			position.y
		)
		
		rock.rotation.y = randf() * TAU
		var scale = rng.randf_range(0.8, 1.2) * rock_scale
		rock.scale = Vector3.ONE * scale
	print("Seed:", noise.seed)


func random_position_in_circle() -> Vector2:
	var angle = rng.randf() * TAU
	var distance = sqrt(rng.randf() * forest_radius)
	
	
	return Vector2(
		cos(angle) * distance,
		sin(angle) * distance
	)
