extends Node3D

@export var on_time: float = 1
@export var off_time: float = 1


func _ready():
	blink()

func blink() -> void:
	# turn it on
	visible = true
	await get_tree().create_timer(on_time).timeout

	# turn it off
	visible = false
	await get_tree().create_timer(off_time).timeout

	# repeat forever
	blink()
