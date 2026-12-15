extends Node3D

@onready var spawner_scene = preload("res://Scenes/enemy_spawner.tscn")
var area_radius: float = 15000
var spawner_count: int = 100
const custom_seed = 76543125572
# The walls are at +/-100; leave room for the enemy collision shape.
const SPAWN_LIMIT := 98.0
var max_spawners = 200
var enemy_difficulty = 0
var generated_spawner_attempts := 0

var variants = [{
		# Fast
		"speed_multi" : 2.0,
		"damage_multi" : 1.2,
		"health_multi" : 0.8,
		"loot_multi" : 1.5
	},{
		# Strong
		"speed_multi" : 1.0,
		"damage_multi" : 2.0,
		"health_multi" : 1.2,
		"loot_multi" : 1.5
	},{
		# Tanky
		"speed_multi" : 0.8,
		"damage_multi" : 1.2,
		"health_multi" : 2.0,
		"loot_multi" : 1.5
	},{
		# Boss
		"speed_multi" : 2.0,
		"damage_multi" : 2.0,
		"health_multi" : 2.0,
		"loot_multi" : 2.0
	}
]

@export var noise_scale: float = 0.08
@export var density_threshold: float = 0.0

@export var enabled: bool = true


var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()

func on_difficulty_increased(difficulty: int):
	enemy_difficulty = difficulty
	if difficulty > 10:
		return
	var multiplier = 1.1 ** float(difficulty)
	generate_spawners.call_deferred(multiplier)

func _ready():
	EnemyManager.difficulty_increased.connect(on_difficulty_increased)
	setup_noise()
	generate_spawners(1)


func setup_noise():
	if custom_seed == 0:
		noise.seed = randi()
	else:
		noise.seed = custom_seed
	noise.frequency = noise_scale
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	rng.seed = noise.seed
	print("Seed:", rng.seed)


func generate_spawners(multiplier: float):
	if not enabled:
		return 
		
	var target_count: int = clampi(int(spawner_count * multiplier), 0, max_spawners)
	for i in range(generated_spawner_attempts, target_count):
		var position = random_position_in_circle()

		var noise_value = noise.get_noise_2d(
			position.x,
			position.y
		)
		if noise_value < density_threshold:
			continue

		var spawner = spawner_scene.instantiate()
		add_child(spawner)

		spawner.position = Vector3(
			position.x,
			0.97,
			position.y
		)

		generated_spawner_attempts = maxi(generated_spawner_attempts, target_count)
		if enemy_difficulty > 2 and rng.randi_range(0, 9) < enemy_difficulty:
			spawner.add_variant(variants[rng.randi_range(0, variants.size() - 1)])
	
func random_position_in_circle() -> Vector2:
	var position := Vector2(INF, INF)
	while absf(position.x) > SPAWN_LIMIT or absf(position.y) > SPAWN_LIMIT:
		var angle = rng.randf() * TAU
		var distance = sqrt(rng.randf() * area_radius)
		position = Vector2(cos(angle) * distance, sin(angle) * distance)
	return position
