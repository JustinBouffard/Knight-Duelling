extends Node3D

@export var enemy_scene = preload("res://Scenes/enemy_knight.tscn")
var enemy: Node3D
var is_waiting_for_respawn = true
var enemy_variant: Dictionary = {}

func add_variant(variant: Dictionary) -> void:
	enemy_variant = variant.duplicate()
	
func _process(delta: float) -> void:
	if is_waiting_for_respawn and (global_position - $"../../Knight".global_position).length() > 30:
		respawn_enemy()
		is_waiting_for_respawn = false

func respawn_enemy():
	enemy = enemy_scene.instantiate()
	enemy.scale *= 0.225

	$"..".add_child(enemy)
	enemy.global_position = global_position
	enemy.reset_physics_interpolation()
	_apply_variant()
	enemy.tree_exited.connect(_on_enemy_removed)
	

func _apply_variant() -> void:
	if enemy_variant.is_empty():
		return

	var speed_multiplier := float(enemy_variant.get("speed_multi", 1.0))
	enemy.set("movement_speed", float(enemy.get("movement_speed")) * speed_multiplier)

	var state_machine := enemy.get_node("EnemyStateMachine") as EnemyStateMachine
	state_machine.health *= float(enemy_variant.get("health_multi", 1.0))
	var health_bar := enemy.get_node("HealthBarViewport/HealthBar") as ProgressBar
	health_bar.max_value = state_machine.health
	health_bar.value = state_machine.health

	var sword := enemy.get_node("AuxScene/Node/Skeleton3D/BoneAttachment3D/Sword")
	sword.set("damage", float(sword.get("damage")) * float(enemy_variant.get("damage_multi", 1.0)))
	enemy.call("set_variant_color", enemy_variant)
	
	var loot = enemy.get("loot_value")
	enemy.set("loot_value", loot * enemy_variant.get("loot_multi"))
	
func _on_enemy_removed() -> void:
	if $RespawnTimer.is_inside_tree():
		$RespawnTimer.start()


func _on_respawn_timer_timeout() -> void:
	is_waiting_for_respawn = true
