extends Node

func _on_player_flashlight_picked_up() -> void:
	$Timer.start()
	
@onready var monster : Node3D = $"../Player/Monster"
@onready var monster_anim : AnimationPlayer = $"../Player/Monster/AnimationPlayer"
@onready var player : Node3D = $"../Player"
@onready var player_anim : AnimationPlayer = $"../Player/AnimationPlayer"
@onready var player_idle_anim : AnimationPlayer = $"../Player/idleAnimation"

@onready var scareCam : Node3D = $"../Player/Monster/ScareCam"
@onready var scareCam_anim : AnimationPlayer = $"../Player/Monster/ScareCam_anim"

func kill_player():
	# Player
	#	Disable Movement and Free Looking
		player.can_move = false
		player.can_look = false
		player.stop_physics = true
	# 	Stop Idle Anim
		player_idle_anim.stop()
		player_anim.play("jumpScare")
		
	# Monster
	#	Jumpscare
		monster_anim.play("jumpScareBAKED")
	# 	Make Visible
		monster.visible = true
		
	# Scare Cam
	#	Set Current
	#	scareCam.visible = true
	#	scareCam.current = true
	#	$"../Player/Head/Camera3D".current = false
	#	Start Anim
	#	scareCam_anim.play("jumpScare")
	
@onready var eyelid_shader = $"../Eyelid Shader"
@onready var eyelid_rect = $"../Eyelid Shader/ColorRect"

func _on_timer_timeout() -> void:
	kill_player()
	eyelid_shader.visible = true
	eyelid_rect.close_eyes()
	eyelid_rect.eyes_closed.connect(_on_death_eyes_closed, CONNECT_ONE_SHOT)

func _on_death_eyes_closed():
		Transition.fade_to_scene("res://main.tscn")
	
	
