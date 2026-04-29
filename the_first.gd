extends Node3D

# Interactions and Animations
@onready var WalkOnLightNoise : AudioStreamPlayer3D = $Audio/SFX/WalkOnLightNoise
@onready var StageWalkOn : AudioStreamPlayer3D = $Audio/SFX/StageWalkOn
@onready var FlickeringLight : AudioStreamPlayer3D = $Audio/SFX/FlickeringLight
@onready var PlayerIdleAnim : AnimationPlayer = $PlayerNode/Player/idleAnimation

@onready var eyelid : ColorRect = $"../MainMenu/EyelidOverlay/ColorRect"
@onready var first_cam : Camera3D = $PlayerNode/Player/Head/Camera3D
@onready var main_cam : Camera3D = $"../Player/Head/Camera3D"

var door_clicked : bool = false

#region Door
func _on_door_area_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		door_clicked = true
		PlayerIdleAnim.stop()
		$PlayerNode/Player/AnimationPlayer.play("LeaveGreenRoom")
		WalkOnLightNoise.play()
		StageWalkOn.play()
		FlickeringLight.play()


func _on_door_area_mouse_entered() -> void:
	if not door_clicked:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)


func _on_door_area_mouse_exited() -> void:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

#endregion

var stage_clicked : bool = false

#region Stage Entrance

func _on_stage_entrance_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		$PlayerNode/Player/AnimationPlayer.play("hallwayToStage")
		#WalkOnLightNoise.stop()
		#StageWalkOn.stop()
		#FlickeringLight.stop()
		PlayerIdleAnim.stop()
		await get_tree().create_timer(2).timeout
		first_cam.start_shake(10)


func _on_stage_entrance_mouse_entered() -> void:
	if not stage_clicked:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)


func _on_stage_entrance_mouse_exited() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

#endregion

@onready var main_name_entering_device : Node3D = $"../GreenRoom/Name Entering Device"

func _on_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == "hallwayToStage":
		crash_and_burn()

func crash_and_burn():
	# Close eyes
	eyelid.close_eyes()
	await get_tree().create_timer(4.1).timeout
	# Swap cameras
	print("camera swap")
	first_cam.current = false
	main_cam.current = true
	# Open eye
	main_name_entering_device.in_the_first = false
	eyelid.wake_up()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
