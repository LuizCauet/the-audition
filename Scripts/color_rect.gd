extends ColorRect

signal eyes_opened
signal idle_started

# Idle animation settings
var is_idling := false
var idle_time := 0.0
var idle_center := 0.45
var idle_range := 0.1
var idle_speed := 0.8
var idle_start_phase := 3.14159  # Starting phase offset (PI = start at center moving down, -PI also works)
var idle_frame_count := 0  # Debug: track idle frames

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

		# Debug: log first 5 frames
		if idle_frame_count < 5:
			print("[PROCESS] Frame ", idle_frame_count, " at ", Time.get_ticks_msec(), " - idle_time: ", idle_time, " openness: ", openness)
			idle_frame_count += 1

func initial_wake_up():
	"""Initial wake-up sequence that transitions to idle state"""
	print("[INITIAL] Wake up called at time: ", Time.get_ticks_msec())

	if current_tween and current_tween.is_valid():
		current_tween.kill()

	is_idling = false

	current_tween = create_tween().set_parallel(false)

	# Flutter open to stage 1 openness
	print("[INITIAL] Stage 1: Going to ", initial_stage1_openness)
	current_tween.tween_property(
		material,
		"shader_parameter/openness",
		initial_stage1_openness,
		initial_stage1_duration
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	current_tween.tween_callback(func():
		print("[INITIAL] Stage 1 complete at ", Time.get_ticks_msec(), " - openness: ", material.get_shader_parameter("openness"))
	)

	# Struggle, close back
	print("[INITIAL] Stage 2: Going to ", initial_stage2_openness)
	current_tween.tween_property(
		material,
		"shader_parameter/openness",
		initial_stage2_openness,
		initial_stage2_duration
	).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	current_tween.tween_callback(func():
		print("[INITIAL] Stage 2 complete at ", Time.get_ticks_msec(), " - openness: ", material.get_shader_parameter("openness"))
	)

	# Open to idle state
	print("[INITIAL] Stage 3: Going to idle center (", idle_center, ")")
	current_tween.tween_property(
		material,
		"shader_parameter/openness",
		idle_center,
		initial_stage3_duration
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

	# Start idle animation
	current_tween.tween_callback(func():
		print("[INITIAL] Stage 3 complete at ", Time.get_ticks_msec(), " - openness: ", material.get_shader_parameter("openness"))
		print("[INITIAL] About to start idle animation")
		start_idle()
	)

func start_idle():
	print("[IDLE] Starting idle animation at ", Time.get_ticks_msec())
	print("[IDLE] Current openness before idle: ", material.get_shader_parameter("openness"))
	# Reset idle_time to ensure smooth transition
	idle_time = 0.0
	idle_frame_count = 0  # Reset frame counter for debug
	is_idling = true
	# Immediately set the first idle frame to avoid a gap
	var openness = idle_center + sin(idle_time * idle_speed + idle_start_phase) * idle_range
	material.set_shader_parameter("openness", openness)
	print("[IDLE] Idle started, new openness: ", material.get_shader_parameter("openness"))
	print("[IDLE] Idle calculation: ", idle_center, " + sin(", idle_time * idle_speed + idle_start_phase, ") * ", idle_range, " = ", openness)
	idle_started.emit()

func wake_up():
	print("Wake up called, current openness: ", material.get_shader_parameter("openness"))

	if current_tween and current_tween.is_valid():
		current_tween.kill()
		print("Killed existing tween")

	is_idling = false

	current_tween = create_tween().set_parallel(false)

	# Flutter open
	print("Stage 1: Going to ", wakeup_stage1_openness)
	current_tween.tween_property(
		material,
		"shader_parameter/openness",
		wakeup_stage1_openness,
		wakeup_stage1_duration
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	current_tween.tween_callback(func(): print("Reached ", wakeup_stage1_openness, ", openness: ", material.get_shader_parameter("openness")))

	# Struggle, close back
	print("Stage 2: Going to ", wakeup_stage2_openness)
	current_tween.tween_property(
		material,
		"shader_parameter/openness",
		wakeup_stage2_openness,
		wakeup_stage2_duration
	).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	current_tween.tween_callback(func(): print("Reached ", wakeup_stage2_openness, ", openness: ", material.get_shader_parameter("openness")))

	# Fully open
	print("Stage 3: Going to ", wakeup_stage3_openness)
	current_tween.tween_property(
		material,
		"shader_parameter/openness",
		wakeup_stage3_openness,
		wakeup_stage3_duration
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	current_tween.tween_callback(func():
		print("Reached 1.0, openness: ", material.get_shader_parameter("openness"))
		eyes_opened.emit()
	)
