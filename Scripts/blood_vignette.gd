extends ColorRect

func _ready() -> void:
	material.set_shader_parameter("intensity", 0.0)

func trigger_blood_effect(duration: float) -> void:
	var tween = create_tween()
	tween.tween_property(
		material,
		"shader_parameter/intensity",
		1.0,
		duration
	).from(0.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
