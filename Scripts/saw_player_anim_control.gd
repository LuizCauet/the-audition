extends AnimationPlayer

@export var speed := 1.0  # normalized per second
@export var max_points := -5000.0

var current_ratio := 0.0
var killing_player : bool = false
var target_ratio = 0

func _ready():
	animation_finished.connect(_on_animation_finished)

var finished_emitted := false


func _process(delta):
	if current_animation != "approach":
		return
	
	if Globals.points <= -5000:
		return

	if not killing_player:
		target_ratio = clamp(
			Globals.points / max_points,
			0.0,
			1.0
		)
	else:
		target_ratio = 1.0

	if not finished_emitted:
		current_ratio = move_toward(
			current_ratio,
			target_ratio,
			speed * delta
		)

		seek(current_ratio * current_animation_length, true)

	if current_ratio >= 1.0 and not finished_emitted:
		finished_emitted = true
		emit_signal("animation_finished", current_animation)

func _on_animation_finished(anim_name : String):
	if anim_name == "unfold":
		current_animation = "approach"
		current_ratio = 0.0
		finished_emitted = false

func _on_main_kill_player() -> void:
	killing_player = true
