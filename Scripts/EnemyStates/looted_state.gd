class_name Looted
extends State

func enter(_msg := {}) -> void:
	pass
	
func exit() -> void:
	state_machine.character_body.queue_free()

func handle_input(_event: InputEvent):
	pass
