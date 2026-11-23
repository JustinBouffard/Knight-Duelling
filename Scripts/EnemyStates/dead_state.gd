class_name Dead
extends State

func enter(_msg := {}) -> void:
	state_machine.isDead = true
	
	state_machine.loot_available = true
	state_machine.character_body.add_to_group("loot")
	
func exit() -> void:
	pass

func handle_input(_event: InputEvent):
	pass
