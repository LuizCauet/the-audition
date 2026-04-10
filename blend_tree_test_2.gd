extends Node3D

@onready var animation_tree : AnimationTree = $AnimationTree

func _ready():
	animation_tree.active = true

var anim_to_index = {
	"play_Rest": 0,
	"play_Q": 1,
	"play_A": 2,
	"play_Z": 3,
	"play_W": 4,
	"play_S": 5,
	"play_X": 6,
	"play_E": 7,
	"play_D": 8,
	"play_C": 9,
	"play_R": 10,
	"play_F": 11,
	"play_V": 12
}

func get_anim_index(_name: String) -> int:
	return anim_to_index.get(_name, -1)

func set_anim(anim_name: String):
	print("SETTING ANIM:", anim_name)
	animation_tree.set("parameters/Playing/transition_request", anim_name)
