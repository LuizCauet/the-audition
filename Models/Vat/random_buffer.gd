extends AnimationPlayer

func _ready():
	var random_time : float = randf_range(0, 30) # anim is 40second long
	await get_tree().create_timer(5).timeout
	seek(random_time, true)
	print("clone seeking time: " + str(random_time))
	print("current position" + str(current_animation_position))
