extends Node3D

@export var on_time: float = 0.3
@export var off_time: float = 0.3
@export var on_energy: float = 1.0
@export var off_energy: float = 0.0

var light: Light3D

func _ready():
	blink()

func blink() -> void:
	# Animate energy up
	var tween := create_tween()
	tween.tween_property(self, "light_energy", on_energy, on_time)
	await tween.finished

	# Animate energy down
	tween = create_tween()
	tween.tween_property(self, "light_energy", off_energy, off_time)
	await tween.finished

	# Repeat forever
	blink()
