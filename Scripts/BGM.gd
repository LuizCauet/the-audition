extends Area3D

@onready var bgmPlayer = get_node("/root/Main/Audio/BGM 78")

func _ready():
	connect("body_entered", Callable(self, "_on_body_entered"))
	connect("body_exited", Callable(self, "_on_body_exited"))

func _on_body_entered(body):
	if body.name == "Player":
		print("Stop the BGM!")
		bgmPlayer.stop()
