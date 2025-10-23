extends Node3D


func _on_door_area_input_event(camera: Node, event: InputEvent, event_position: Vector3, normal: Vector3, shape_idx: int) -> void:
	print("Door Area Entered")
	if event is InputEventMouseButton and event.pressed:
		print("Door Clicked")
		$Player/AnimationPlayer.play("LeaveGreenRoom")



func _on_stage_entrance_input_event(camera: Node, event: InputEvent, event_position: Vector3, normal: Vector3, shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed:
		print("Enter Stage")
		$Player/AnimationPlayer.play("hallwayToStage")
