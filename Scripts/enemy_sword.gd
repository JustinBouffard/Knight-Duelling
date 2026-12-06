extends Node3D

var damage = 10
var is_active := false:
	set(value):
		if is_active == value:
			return
		is_active = value
		if value:
			hit_bodies.clear()

var hit_bodies: Array[Node3D] = []

func _on_static_body_3d_body_entered(body: Node3D) -> void:
	_try_hit(body)

func _try_hit(body: Node3D) -> void:
	if not is_active or body in hit_bodies:
		return
	if body is CharacterBody3D and body.name != "EnemyKnight" and body.has_method("handle_hit"):
		hit_bodies.append(body)
		body.handle_hit(damage)
