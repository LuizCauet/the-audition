extends ColorRect

signal eyes_opened
signal idle_started
signal eyes_closed

# Death close openness values (1 = fully open, 0 = fully closed)
var close_stage1_openness := 0.3    # Eyelids sweep in
var close_stage2_openness := 0.6    # Flutter back open (struggle)
var close_stage3_openness := 0.0    # Fully shut

# Death close timing
var close_stage1_duration := 2    # Sweep in from open
var close_stage2_duration := 0.3    # Flutter back open
var close_stage3_duration := 2.0    # Close fully

# Idle animation settings
var is_idling := false
var idle_time := 0.0
var idle_center := 0.45
var idle_range := 0.1
var idle_speed := 0.8
var idle_start_phase := 3.14159  # Starting phase offset (PI = start at center moving down, -PI also works)

# Initial wake-up openness values (game start)
var initial_stage1_openness := 0.35   # Flutter open
var initial_stage2_openness := 0.25  # Close/struggle
# Stage 3 uses idle_center

# Button press wake-up openness values
var wakeup_stage1_openness := 0.6   # Flutter open
var wakeup_stage2_openness := 0.35  # Close/struggle
var wakeup_stage3_openness := 1.0   # Fully open

# Initial wake-up timing (game start)
var initial_stage1_duration := 1  # Flutter open to 0.5
var initial_stage2_duration := 0.6  # Close to 0.25
var initial_stage3_duration := 1  # Open to idle center

# Button press wake-up timing
var wakeup_stage1_duration := 0.8  # Flutter open to 0.5
var wakeup_stage2_duration := 0.6  # Close to 0.25
var wakeup_stage3_duration := 1.2  # Fully open to 1.0

var current_tween: Tween

func _ready():
	material.set_shader_parameter("openness", 0.0)

func _process(delta):
	if is_idling:
		idle_time += delta
		var openness = idle_center + sin(idle_time * idle_speed + idle_start_phase) * idle_range
		material.set_shader_parameter("openness", openness)

func initial_wake_up():
	"""Initial wake-up sequence that transitions to idle state"""
	#print("Starting initial wake animation")

	if current_tween and current_tween.is_valid():
		current_tween.kill()

	is_idling = false

	current_tween = create_tween().set_parallel(false)

	# Flutter open to stage 1 openness
	current_tween.tween_property(
		material,
		"shader_parameter/openness",
		initial_stage1_openness,
		initial_stage1_duration
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

	# Struggle, close back
	current_tween.tween_property(
		material,
		"shader_parameter/openness",
		initial_stage2_openness,
		initial_stage2_duration
	).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)

	# Open to idle state
	current_tween.tween_property(
		material,
		"shader_parameter/openness",
		idle_center,
		initial_stage3_duration
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

	# Start idle animation
	current_tween.tween_callback(func():
		start_idle()
	)

func start_idle():
	#print("Starting idle animation")
	# Reset idle_time to ensure smooth transition
	idle_time = 0.0
	is_idling = true
	# Immediately set the first idle frame to avoid a gap
	var openness = idle_center + sin(idle_time * idle_speed + idle_start_phase) * idle_range
	material.set_shader_parameter("openness", openness)
	idle_started.emit()

func close_eyes():
	"""Reverse of initial_wake_up: eyes close from open state"""
	if current_tween and current_tween.is_valid():
		current_tween.kill()

	is_idling = false

	# Start fully offscreen (slightly past open so eyelids aren't visible)
	material.set_shader_parameter("openness", 1.2)

	current_tween = create_tween().set_parallel(false)

	# Eyelids sweep in from top/bottom
	current_tween.tween_property(
		material,
		"shader_parameter/openness",
		close_stage1_openness,
		close_stage1_duration
	).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)

	# Flutter back open briefly (struggle)
	current_tween.tween_property(
		material,
		"shader_parameter/openness",
		close_stage2_openness,
		close_stage2_duration
	).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)

	# Close fully
	current_tween.tween_property(
		material,
		"shader_parameter/openness",
		close_stage3_openness,
		close_stage3_duration
	).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)

	current_tween.tween_callback(func():
		eyes_closed.emit()
	)

func wake_up():
	print("Starting full wakeup")
	print("emitting eyes opened")
	eyes_opened.emit()

	if current_tween and current_tween.is_valid():
		current_tween.kill()

	is_idling = false

	current_tween = create_tween().set_parallel(false)

	# Flutter open
	current_tween.tween_property(
		material,
		"shader_parameter/openness",
		wakeup_stage1_openness,
		wakeup_stage1_duration
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

	# Struggle, close back
	current_tween.tween_property(
		material,
		"shader_parameter/openness",
		wakeup_stage2_openness,
		wakeup_stage2_duration
	).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)

	# Fully open
	current_tween.tween_property(
		material,
		"shader_parameter/openness",
		wakeup_stage3_openness,
		wakeup_stage3_duration
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	current_tween.tween_callback(func():
		eyes_opened.emit()
	)
