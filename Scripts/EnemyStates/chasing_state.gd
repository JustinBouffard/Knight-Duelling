class_name Chasing
extends State

var is_still_in_attack_range = false

func enter(_msg := {}) -> void:
	is_still_in_attack_range = false
	state_machine.isRunning = true
	state_machine.update_animations()
	state_machine.animation_tree.set("parameters/TimeSeek/seek_request", 0.0)
	for body: Node3D in $"../../AttackArea".get_overlapping_bodies():
		if body.name == "Knight":
			is_still_in_attack_range = true
			return

	
func exit() -> void:
	state_machine.isRunning = false

func update(_delta: float) -> void:
	if state_machine.health <= 0:
		state_machine.transition_to("Dead")
	elif is_still_in_attack_range:
		state_machine.transition_to("Attacking")
	elif (state_machine.character_body.velocity.length() <= 0.1):
		state_machine.transition_to("Idle")
	
