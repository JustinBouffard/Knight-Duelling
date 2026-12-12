class_name Looted
extends State

func enter(_msg := {}) -> void:
	state_machine.isDead = true
<<<<<<< HEAD
	get_tree().create_timer(10).connect("timeout", on_timer_timeout)
	
func exit() -> void:
	EnemyManager.kill()
=======
	get_tree().create_timer(10, false).connect("timeout", on_timer_timeout)
	
func exit() -> void:
>>>>>>> main
	state_machine.character_body.queue_free()

func on_timer_timeout():
	exit()
