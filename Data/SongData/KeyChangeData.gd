extends Resource
class_name KeyChangeData

@export var beat : int
@export var scale: Globals.SCALES :
	set(v):
		scale = v
	get:
		return scale

enum starting_keys {Q, W, E, R}

@export var starting_key : starting_keys
