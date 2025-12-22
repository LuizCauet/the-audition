extends Area3D

@onready var timer = get_node("/root/Main/Stage/Timer/Timer")
@onready var PlayerIdleAnim = get_node("/root/Main/Player/idleAnimation")
@onready var NameplatesAnim = $"../Nameplates/AnimationPlayer"

func _ready():
	connect("body_entered", Callable(self, "_on_body_entered"))

func _on_body_entered(body):
	if body.name == "Player":
		NameplatesAnim.play("setup")
		PlayerIdleAnim.play("idleAnimation")
