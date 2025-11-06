extends Control

@onready var base_size = Vector2(1920, 1080)
@onready var doorAnimationPlayer = get_node("/root/Main/GreenRoom/door/AnimationPlayer")

func _ready():
	_scale_ui()

func _scale_ui():
	var viewport_size = get_viewport_rect().size
	var scale_factor = viewport_size / base_size
	scale = Vector2(min(scale_factor.x, scale_factor.y), min(scale_factor.x, scale_factor.y))

func _on_start_pressed() -> void:
	$CanvasLayer.hide()
	hide()
	$GreenRoomDoorTimer.wait_time = _randomizeWaitTime()
	$GreenRoomDoorTimer.start()

func _randomizeWaitTime() -> float:
	var random = randf()
	var wait_time : float
	
	return 1
	
	if random < 0.1:
		wait_time = randf_range(10, 20)
	elif random < 0.8:
		wait_time = randf_range(15, 25)
	else:
		wait_time = randf_range(25, 40)
	
	return wait_time
