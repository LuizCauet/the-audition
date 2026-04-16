extends Node3D

# Rotation limits (in degrees)
const MIN_ANGLE := -90.0
const MAX_ANGLE :=  90.0

# Globals.points is assumed to be in [-5000, 5000]
const MIN_POINTS := -5000.0
const MAX_POINTS :=  5000.0

func _process(_delta: float) -> void:
	# Get the current points value
	var points = clamp(Globals.points, MIN_POINTS, MAX_POINTS)

	# Normalize points → [0, 1]
	var normalized_points = (points - MIN_POINTS) / (MAX_POINTS - MIN_POINTS)

	# Map normalized value to angle range
	var target_angle_deg = lerp(MIN_ANGLE, MAX_ANGLE, normalized_points)

	# Apply rotation (convert degrees → radians)
	rotation.y = deg_to_rad(target_angle_deg)
