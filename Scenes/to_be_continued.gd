extends Node3D

func _on_animation_player_animation_finished(_anim_name: StringName) -> void:
	Transition.fade_to_scene("res://main.tscn")
	
