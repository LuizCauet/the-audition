extends Node3D

var default_scale : Vector3 = Vector3(0.263, 0.263, 0.263)
var default_position : Vector3 = Vector3(0.07, 0.628, 0.284)

func _ready() -> void:
	position = default_position
	scale = default_scale

func _on_main_walking_to_hallway() -> void:
	position = Vector3(0.053, 0.699, 0.262)
	scale = Vector3(0.227, 0.227, 0.227)
	print("guitar shrunk")
