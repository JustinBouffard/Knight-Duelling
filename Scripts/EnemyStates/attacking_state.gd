class_name Attacking
extends State


func enter(_msg := {}) -> void:
	state_machine.isAttacking = true
	state_machine.animation_tree.connect("animation_finished", on_animation_finished)

	
func exit() -> void:
	state_machine.isAttacking = false
	state_machine.animation_tree.disconnect("animation_finished", on_animation_finished)

func update(_delta: float) -> void:
	if state_machine.health <= 0:
		state_machine.transition_to("Dead")

func on_animation_finished():
	state_machine.transition_to("Chasing")
