extends AnimationPlayer

@export var speed := 1.0  # normalized per second

var current_ratio := 0.0

func _ready():
	play("approach")

func _process(delta):
	if Globals.points >= 0:
		seek(0)
		return
	
	var target_ratio : float = Globals.points / -5000.0
	
	if current_ratio == target_ratio:
		return
		
	current_ratio = move_toward(
		current_ratio,
		target_ratio,
		speed * delta
	)
	seek(current_ratio * current_animation_length, true)
