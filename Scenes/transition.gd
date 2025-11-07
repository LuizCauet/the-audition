extends CanvasLayer

@onready var animationPlayer = $AnimationPlayer

func _ready() -> void:
	hide()

func fade_to_scene(scene_path: String):
	visible = true
	animationPlayer.play("fade_in")
	await animationPlayer.animation_finished
	get_tree().change_scene_to_file(scene_path)
	animationPlayer.play("fade_out")
	await animationPlayer.animation_finished
	hide()
