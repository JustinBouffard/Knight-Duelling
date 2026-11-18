class_name Chasing
extends State

func enter(_msg := {}) -> void:
	state_machine.isRunning = true
	
func exit() -> void:
	state_machine.isRunning = false

func update(_delta: float) -> void:
	var character_body: CharacterBody3D = state_machine.character_body
	if state_machine.health <= 0:
		state_machine.transition_to("Dead")
	elif (character_body.velocity.length() <= 10):
		state_machine.transition_to("Idle")
	elif false:
		state_machine.transition_to("Attacking")
