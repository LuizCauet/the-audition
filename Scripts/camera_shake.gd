extends Camera3D

@export var max_intensity : float = 0.015
@export var shake_duration : float = 4.0

var _shaking : bool = false
var _elapsed : float = 0.0

func start_shake(duration : float = shake_duration) -> void:
	shake_duration = duration
	_elapsed = 0.0
	_shaking = true

func stop_shake() -> void:
	_shaking = false
	h_offset = 0.0
	v_offset = 0.0

func _process(delta: float) -> void:
	if not _shaking:
		return

	_elapsed += delta
	if _elapsed >= shake_duration:
		stop_shake()
		return

	# Bell curve: ramp up to peak at midpoint, then ease out to zero
	var t : float = _elapsed / shake_duration
	var envelope : float = sin(t * PI)
	var intensity : float = max_intensity * envelope
	h_offset = randf_range(-intensity, intensity)
	v_offset = randf_range(-intensity, intensity)
