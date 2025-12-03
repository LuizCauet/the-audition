extends Area3D

@onready var bgmPlayer = get_node("/root/Main/Audio/BGM 78")
@onready var PlayerIdleAnim = get_node("/root/Main/Player/idleAnimation")

func _ready():
	connect("body_entered", Callable(self, "_on_body_entered"))
	connect("body_exited", Callable(self, "_on_body_exited"))

func _on_body_entered(body):
	if body.name == "Player":
		print("Stop the BGM!")
		PlayerIdleAnim.play("idleAnimation")
		GlobalCrowdManager.emit_signal("start_crowd_idle")
		BGMManager.stop_all_bgm()
