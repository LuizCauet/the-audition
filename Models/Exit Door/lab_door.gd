extends Node3D

@onready var player_anim : AnimationPlayer = $"../../../Player/AnimationPlayer"
@onready var labDoor_player : AnimationPlayer = $"../AnimationPlayer"

func _on_handle_area_mouse_entered() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_handle_area_mouse_exited() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _on_handle_area_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		labDoor_player.play("open")
		player_anim.play("escapeLab")
