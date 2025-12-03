extends ColorRect

signal eyes_opened
signal idle_started

var is_idling := false
var idle_time := 0.0
var idle_center := 0.4
var idle_range := 0.1
var idle_speed := 0.8

func _ready():
	material.set_shader_parameter("openness", 0.0)

func _process(delta):
	if is_idling:
		idle_time += delta
		var openness = idle_center + sin(idle_time * idle_speed) * idle_range
		material.set_shader_parameter("openness", openness)

func start_idle():
	var tween = create_tween()
	tween.tween_property(
		material,
		"shader_parameter/openness",
		idle_center,
		1.0
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(func():
		is_idling = true
		idle_started.emit()
	)

func wake_up():
	is_idling = false
	
	# Get current openness value to start from
	var current = material.get_shader_parameter("openness")
	
	var tween = create_tween()
	
	tween.tween_property(
		material,
		"shader_parameter/openness",
		0.5,
		0.8
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	
	tween.tween_property(
		material,
		"shader_parameter/openness",
		0.35,
		0.4
	).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	
	tween.tween_property(
		material,
		"shader_parameter/openness",
		1.0,
		1.2
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	
	tween.tween_callback(func(): eyes_opened.emit())
