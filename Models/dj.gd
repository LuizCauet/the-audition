extends Node3D

@export var rotation_amount_deg: float = 5.0 # max rotation angle in degrees
@export var rotation_speed: float = 1.0      # base speed of oscillation
@export var randomize_interval: float = 2.0   # how often to change speed randomly

var time := 0.0
var current_speed := 1.0

func _ready():
	randomize()
	_set_random_speed()
	$Timer.wait_time = randomize_interval
	$Timer.start()

func _process(delta):
	time += delta * current_speed
	var angle = deg_to_rad(rotation_amount_deg) * sin(time * rotation_speed)
	rotation.y = angle

func _set_random_speed():
	current_speed = randf_range(0.8, 1.3)

func _on_timer_timeout() -> void:
	_set_random_speed()
