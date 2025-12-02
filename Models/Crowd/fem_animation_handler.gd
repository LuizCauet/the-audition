extends AnimationPlayer

# After choosing a cheer animation, stop reacting to beats
var locked := false

# Cheer animations and their relative weights
var cheer_anims := [
	"cheer1",
	"cheer2",
]

func _ready() -> void:
	GlobalCrowdManager.connect("start_crowd_idle", Callable(self, "_on_start_idle"))
	BeatManager.connect("beat", Callable(self, "_on_beat"))
	# Make sure it starts idle
	seek(randf())

func _on_start_idle():
	play("femIdle")
	seek(randf())

func _on_beat(beat_count):
	if locked:
		return   # This model already picked a cheer. Ignore future beats.

	var probability := cheering_probability(beat_count)

	if randf() <= probability:
		# Choose a cheer animation
		var chosen = cheer_anims[randi() % cheer_anims.size()]

		play(chosen)
		locked = true   # Freeze this model on its new animation forever

func cheering_probability(beat_count: int) -> float:
	var max_beats : float = 300.0  # end of song
	var t : float = clamp(beat_count / max_beats, 0.0, 1.0)

	# Curve shape (slow start, fast end):
	# Lower exponent = slower rise. Higher = more dramatic rise.
	var exponent : float = 3.0
	return pow(t, exponent)
