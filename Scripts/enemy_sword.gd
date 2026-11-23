extends Node3D

var damage = 10

func _on_static_body_3d_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D and body.name != "EnemyKnight" and body.has_method("handle_hit"):
		body.handle_hit(damage)
		
