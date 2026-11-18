class_name EnemyStateMachine
extends StateMachine

var isRunning = false
var isDead = false
var isIdle = false
var isAttacking = false

var health: float = 100.0
@export var animation_tree: AnimationTree
@export var character_body: CharacterBody3D
