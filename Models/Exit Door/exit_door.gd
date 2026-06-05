extends Node3D

@onready var animPlayer : AnimationPlayer = $Rotator/AnimationPlayer
@onready var mainNode : Node3D = $"../../../../../.."
@onready var player_anim : AnimationPlayer = $"../../../../../../Player/AnimationPlayer"
@onready var variant_id : String

var anim_name : String = "open"
@onready var rotator_node = $".."

func _ready() -> void:
	if Globals.run_count >= 4:
		# Hint that door opens
		anim_name = "open_2"
		rotator_node.rotation_degrees.y = 18.3

func _on_handle_area_mouse_entered() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_handle_area_mouse_exited() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _on_handle_area_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		variant_id = mainNode.chosenVariant.id
		
		if variant_id == "Near-Future":
			player_anim.play("enterLab")
			$"../OpenDoorPlayer".play(anim_name)
		else:
			animPlayer.play("try_handle")
