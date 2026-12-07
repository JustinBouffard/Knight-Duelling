extends Node3D

@export var enemy_scene = preload("res://Scenes/enemy_knight.tscn")
var enemy: Node3D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	respawn_enemy.call_deferred()


func respawn_enemy():
	enemy = enemy_scene.instantiate()
	enemy.scale *= 0.225

	$"..".add_child(enemy)
	enemy.global_position = global_position

	enemy.tree_exited.connect(_on_enemy_removed)
	
	
func _on_enemy_removed() -> void:
	$RespawnTimer.start()


func _on_respawn_timer_timeout() -> void:
	respawn_enemy()
