class_name Looted
extends State

func enter(_msg := {}) -> void:
	state_machine.isDead = true
	get_tree().create_timer(10, false).connect("timeout", on_timer_timeout)
	
func exit() -> void:
	EnemyManager.kill()
	state_machine.character_body.queue_free()

func on_timer_timeout():
	exit()
