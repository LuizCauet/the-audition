extends CanvasLayer

@onready var animationPlayer = $AnimationPlayer

const BUS_NAME := "Master"
const FADE_TIME := 2
const SILENT_DB := -45.0

func _ready() -> void:
	hide()

func fade_audio(target_db: float, duration: float):
	var bus_index = AudioServer.get_bus_index(BUS_NAME)
	var tween = create_tween()
	tween.tween_method(
		func(vol): AudioServer.set_bus_volume_db(bus_index, vol),
		AudioServer.get_bus_volume_db(bus_index),
		target_db,
		duration
	)
	await tween.finished

func fade_to_scene(scene_path: String):
	visible = true
	
	fade_audio(SILENT_DB, FADE_TIME)
	
	animationPlayer.play("fade_in")
	await animationPlayer.animation_finished
	
	get_tree().change_scene_to_file(scene_path)
	
	await fade_audio(0.0, FADE_TIME) # restore volume
	
	animationPlayer.play("fade_out")
	await animationPlayer.animation_finished
	hide()
