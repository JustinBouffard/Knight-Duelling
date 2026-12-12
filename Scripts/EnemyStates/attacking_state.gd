class_name Attacking
extends State


func enter(_msg := {}) -> void:
	state_machine.character_body.movement_speed /= 4
	state_machine.isAttacking = true
	var sound: AudioStreamPlayer3D = $"../../AttackSound"
	if sound.stream:
		sound.play()
	$"../../AuxScene/Node/Skeleton3D/BoneAttachment3D/Sword".is_active = true

	
func exit() -> void:
	state_machine.character_body.movement_speed *= 4
	$"../../AuxScene/Node/Skeleton3D/BoneAttachment3D/Sword".is_active = false
	state_machine.isAttacking = false
	print("Slash end")

func update(_delta: float) -> void:
	if state_machine.health <= 0:
		state_machine.transition_to("Dead")
		
func on_animation_finished(anim_name: StringName):
	if anim_name == "Slash" and state_machine.state == self and state_machine.health > 0:
		state_machine.transition_to("Chasing")
