extends Node3D



func _on_fingerprint_area_mouse_entered() -> void:
	if printed:
		return

	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

var printed = false
func _on_fingerprint_area_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if printed:
		return
		
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		$AnimationPlayer.play("fingerprint")
		printed = true

func _on_fingerprint_area_mouse_exited() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _on_animation_player_animation_finished(_anim_name: StringName) -> void:
	if _anim_name == "fingerprint":
		Transition.fade_to_scene("res://main.tscn")
