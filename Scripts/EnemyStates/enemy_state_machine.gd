class_name EnemyStateMachine
extends StateMachine

var isRunning = false
var isDead = false
var isIdle = false
var isAttacking = false

var health: float = 100.0
@export var animation_tree: AnimationTree
@export var character_body: CharacterBody3D

func _ready() -> void:
	super._ready()

func _process(delta: float) -> void:
	super._process(delta)
	update_animations()
	
	
func update_animations():
	animation_tree["parameters/conditions/isIdle"] = isIdle
	animation_tree["parameters/conditions/isRunning"] = isRunning
	animation_tree["parameters/conditions/isDead"] = isDead
	animation_tree["parameters/conditions/isAttacking"] = isAttacking
	
