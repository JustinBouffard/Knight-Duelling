class_name Attacking
extends State

func enter(_msg := {}) -> void:
	state_machine.isAttacking = true

	
func exit() -> void:
	pass

func update(_delta: float) -> void:
	if state_machine.health <= 0:
		state_machine.transition_to("Dead")
