extends Node3D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

enum {play_Rest,APLAY,DPLAY,XPLAY}
var curAnim = play_Rest

@onready var animation_tree: AnimationTree = $AnimationTree

@export var blend_speed = 15

var Aplay_val = 0
var Dplay_val = 0
var Xplay_val = 0

func _physics_process(delta):
	handle_animations(delta)
	
	curAnim = APLAY

func handle_animations(delta):
	match curAnim:
		play_Rest:
			Aplay_val = lerpf(Aplay_val,0,blend_speed*delta)
			Dplay_val = lerpf(Dplay_val,0,blend_speed*delta)
			Xplay_val = lerpf(Xplay_val,0,blend_speed*delta)
		APLAY:
			Aplay_val = lerpf(Aplay_val,1,blend_speed*delta)
			Dplay_val = lerpf(Dplay_val,0,blend_speed*delta)
			Xplay_val = lerpf(Xplay_val,0,blend_speed*delta)
		DPLAY:
			Aplay_val = lerpf(Aplay_val,0,blend_speed*delta)
			Dplay_val = lerpf(Dplay_val,1,blend_speed*delta)
			Xplay_val = lerpf(Xplay_val,0,blend_speed*delta)
		XPLAY:
			Aplay_val = lerpf(Aplay_val,0,blend_speed*delta)
			Dplay_val = lerpf(Dplay_val,0,blend_speed*delta)
			Xplay_val = lerpf(Xplay_val,1,blend_speed*delta)

func update_tree():
	animation_tree["parameters/Aplay/blend_amount"] = Aplay_val
	animation_tree["parameters/Dplay/blend_amount"] = Dplay_val
	animation_tree["parameters/Xplay/blend_amount"] = Xplay_val
