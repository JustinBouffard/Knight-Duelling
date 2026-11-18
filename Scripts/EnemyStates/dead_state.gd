class_name Dead
extends State

func enter(_msg := {}) -> void:
	state_machine.isDead = true
	
func exit() -> void:
	pass

func handle_input(_event: InputEvent):
	pass
