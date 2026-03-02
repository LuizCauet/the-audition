extends Node3D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

enum {play_Rest,QPLAY,APLAY,ZPLAY,WPLAY,SPLAY,XPLAY,EPLAY,DPLAY,CPLAY,RPLAY,FPLAY,VPLAY}
var curAnim = play_Rest

@onready var animation_tree: AnimationTree = $AnimationTree

func handle_animations():
	match curAnim:
		play_Rest:
			animation_tree.set("parameters/Movement/transition_request","play_Rest")
		QPLAY: 
			animation_tree.set("parameters/Movement/transition_request","play_Q")
		APLAY:
			animation_tree.set("parameters/Movement/transition_request","play_A")
		ZPLAY:
			animation_tree.set("parameters/Movement/transition_request","play_Z")
		WPLAY:
			animation_tree.set("parameters/Movement/transition_request","play_W")
		SPLAY:
			animation_tree.set("parameters/Movement/transition_request","play_S")
		XPLAY:
			animation_tree.set("parameters/Movement/transition_request","play_X")
		EPLAY:
			animation_tree.set("parameters/Movement/transition_request","play_E")
		DPLAY:
			animation_tree.set("parameters/Movement/transition_request","play_D")
		CPLAY:
			animation_tree.set("parameters/Movement/transition_request","play_C")
		RPLAY:
			animation_tree.set("parameters/Movement/transition_request","play_R")
		FPLAY:
			animation_tree.set("parameters/Movement/transition_request","play_F")
		VPLAY:
			animation_tree.set("parameters/Movement/transition_request","play_V")
