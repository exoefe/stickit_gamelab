class_name CharacterSkin extends Node3D

@onready var animation_tree = %AnimationTree
@onready var state_machine : AnimationNodeStateMachinePlayback = animation_tree.get("parameters/StateMachine/playback")
@onready var move_tilt_path : String = "parameters/StateMachine/Move/tilt/add_amount"

func _ready():
	pass
	
func idle():
	state_machine.travel("Idle")

func move():
	state_machine.travel("Move")

func jump():
	state_machine.travel("Jump")
	
func fall():
	state_machine.travel("Fall")

func activatePogo():
	state_machine.travel("Pogo")
