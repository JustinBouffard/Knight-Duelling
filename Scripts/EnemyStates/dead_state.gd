class_name Dead
extends State

func enter(_msg := {}) -> void:
	state_machine.isDead = true
	var sound: AudioStreamPlayer3D = $"../../DeathSound"
	if sound.stream:
		sound.play()
	state_machine.character_body.collision_layer = 0
	state_machine.loot_available = true
	state_machine.character_body.add_to_group("loot")
	
	state_machine.character_body.agent_active = false
func exit() -> void:
	pass

func update(_delta: float) -> void:
	if state_machine.loot_collected:
		state_machine.transition_to("Looted")
