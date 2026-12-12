extends Node3D

@export var enemy_scene = preload("res://Scenes/enemy_knight.tscn")
var enemy: Node3D
var is_waiting_for_respawn = true

	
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

	enemy.tree_exited.connect(_on_enemy_removed)
func _on_enemy_removed() -> void:
	if $RespawnTimer.is_inside_tree():
		$RespawnTimer.start()


func _on_respawn_timer_timeout() -> void:
	is_waiting_for_respawn = true
