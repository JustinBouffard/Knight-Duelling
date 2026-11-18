class_name EnemyIdle
extends State

func enter(_msg := {}) -> void:
	pass
	
func exit() -> void:
	pass

func update(_delta: float) -> void:
	if state_machine.health <= 0:
		state_machine.transition_to("Dead")
	
