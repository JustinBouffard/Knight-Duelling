class_name Looted
extends State

func enter(_msg := {}) -> void:
	state_machine.isDead = true
