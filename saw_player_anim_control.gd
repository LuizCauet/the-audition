extends AnimationPlayer

@export var speed := 1.0  # normalized per second
@export var max_points := -5000.0

var current_ratio := 0.0

func _ready():
	current_animation = "approach"

func _process(delta):
	if Globals.points <= -5000:
		return
	# Convert points → 0..1
	var target_ratio = clamp(
		Globals.points / max_points,
		0.0,
		1.0
	)

	current_ratio = move_toward(
		current_ratio,
		target_ratio,
		speed * delta
	)

	seek(current_ratio * current_animation_length, true)
