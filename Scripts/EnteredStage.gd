extends Area3D

@onready var timer = get_node("/root/Main/Stage/Timer/Timer")
@onready var Song1 = get_node("/root/Main/Audio/Song1")
@onready var PlayerIdleAnim = get_node("/root/Main/Player/idleAnimation")

func _ready():
	connect("body_entered", Callable(self, "_on_body_entered"))

func _on_body_entered(body):
	if body.name == "Player":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		timer.wait_time = 60 + 60 + 15
		timer.start()
		BeatManager.set_bpm(160)
		Song1.play()
		BeatManager.start()
		PlayerIdleAnim.play("idleAnimation")
