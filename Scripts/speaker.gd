extends Node3D

var CALM := Vector3(1.04, 1.04, 1)
var NORMAL := Vector3(1.10, 1.10, 1)
var INTENSE = Vector3(1.20, 1.20, 1)
var pulse_scale := CALM

@export var pulse_duration := 0.1

var base_scale := Vector3(0.381, 0.381, 0.31)

func _ready() -> void:
	BeatManager.connect("beat", Callable(self, "_on_beat"))

func _on_beat(_beat_count):
	scale = base_scale
	
	# Mapped for song1
	if _beat_count == 4 * 8:
		pulse_scale = NORMAL
	elif _beat_count == 57:
		pulse_scale = CALM
	elif _beat_count == 61:
		pulse_scale = NORMAL
	elif _beat_count == 65:
		pulse_scale = INTENSE
	
	var tween = get_tree().create_tween()
	tween.tween_property(self, "scale", base_scale * pulse_scale, pulse_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", base_scale, pulse_duration * 2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
