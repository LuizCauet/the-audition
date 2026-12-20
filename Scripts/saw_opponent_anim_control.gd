extends AnimationPlayer

@export var speed := 1.0  # normalized per second
@export var max_points := 5000.0

var current_ratio : float = 0.0
var target_ratio : float = 0
var killing_opponent : bool = false

func _ready():
	pass

func _process(delta):
	if current_animation != "approach":
		return
	
	# Convert points → 0..1
	if not killing_opponent:
		target_ratio = clamp(
			Globals.points / max_points,
			0.0,
			1.0
		)
	else:
		target_ratio = 1.0

	current_ratio = move_toward(
		current_ratio,
		target_ratio,
		speed * delta
	)

	seek(current_ratio * current_animation_length, true)

func _on_kill_opponent() -> void:
	killing_opponent = true


func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name == "unfold":
		current_animation = "approach"
		current_ratio = 0.0
