extends ColorRect

func _ready():
	material.set_shader_parameter("openness", 0.0)
	await get_tree().create_timer(2).timeout
	open_eyes()

func open_eyes():
	var tween = create_tween()
	
	# First flutter open to 50%
	tween.tween_property(
		material,
		"shader_parameter/openness",
		0.5,
		0.8
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	
	# Struggle, close back to 35%
	tween.tween_property(
		material,
		"shader_parameter/openness",
		0.35,
		0.9
	).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	
	# Finally open fully
	tween.tween_property(
		material,
		"shader_parameter/openness",
		1.0,
		1.2
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
