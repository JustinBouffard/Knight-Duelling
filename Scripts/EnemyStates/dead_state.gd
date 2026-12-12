class_name Dead
extends State

func enter(_msg := {}) -> void:
	EnemyManager.kill()
	state_machine.isDead = true
	$"../../CollisionShape3D".disabled = true
	state_machine.loot_available = true
	state_machine.character_body.add_to_group("loot")
	
	state_machine.character_body.agent_active = false
func exit() -> void:
	pass

func update(_delta: float) -> void:
	if state_machine.loot_collected:
		state_machine.transition_to("Looted")
