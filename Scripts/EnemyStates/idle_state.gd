class_name EnemyIdle
extends State

func enter(_msg := {}) -> void:
	state_machine.isIdle = true
	
func exit() -> void:
	state_machine.isIdle = false

func update(_delta: float) -> void:
	var character_body: CharacterBody3D = state_machine.character_body
	if state_machine.health <= 0:
		state_machine.transition_to("Dead")
	elif (character_body.velocity.length() >= 0.01):
		state_machine.transition_to("Chasing")
	
