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
	var randomTime = randf_range(15, 30)
	$GreenRoomDoorTimer.wait_time = randomTime
	$GreenRoomDoorTimer.start()
	
