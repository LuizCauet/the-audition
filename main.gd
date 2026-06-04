# Mostly Clicks & Animations
extends Node3D

# PLACEHOLDER to prevent clicking through main menu
var game_started = false
# -----

var animating = false
var inspecting = false
var inspectedObject
enum {GUITAR, TV, NPC}

# Door Clicking
var door_open = false
var door_clicked = false

@onready var jumpscare := $Audio/jumpscare
@onready var DJAnimationPlayer := $Stage/dj/AnimationPlayer
@onready var Player := $Player
@onready var Opponent1 := $"Opponents/Opponent 1"
@onready var PlayerIdleAnim := $Player/idleAnimation
@onready var song_manager : SongManager = $Audio/SongManager
@onready var PropsContainer : Node3D = $GreenRoom/Props
@onready var name_entering_device : Node3D = $"GreenRoom/Name Entering Device"

var chosenVariant : VariantResource
var player_name : String

# The First
@onready var TheFirstPlayer : CharacterBody3D = $TheFirst/PlayerNode/Player

signal chosen_variant_signal(VariantResource)

var in_theFirst : bool = false

func on_TheFirst_signal():
	print("The First Signal Arrived")
	in_theFirst = true
	await get_tree().create_timer(1).timeout
	name_entering_device.set_input_enabled(false)

func _ready():
	print("Run_count: " + str(Globals.run_count))
	
	VenueManager.connect("the_first", on_TheFirst_signal)
	Globals.points = 0
	
	# Register BGMs with singleton, make sure paths are correct
	BGMManager.register_bgms([
		$Audio/"BGM 78",
		$Audio/"BGM techno",
	])

	BGMManager.play_next_bgm()
	
	# Load Venue Props
	chosenVariant = VenueManager.apply_new_variant(PropsContainer)
	
	#  The First
	if in_theFirst:
		# Send to diff room
		print("The First Picked")
		$Player/Head/Camera3D.current = false
		$TheFirst/PlayerNode/Player/Head/Camera3D.current = true
		$MainMenu.flicker_and_turn_on_light($"TheFirst/GreenRoom/Name Entering Device/KeyboardLight")
	
	chosen_variant_signal.emit(chosenVariant)
	checkVariantFlags(chosenVariant)
	
	if Globals.run_count > 1:
		$MainMenu/CanvasLayer.visible = false
		await get_tree().create_timer(5).timeout
		$MainMenu/EyelidOverlay/ColorRect.wake_up()
		$MainMenu.flicker_and_turn_on_light($"GreenRoom/Name Entering Device/KeyboardLight")
		BGMManager.raise_volume()

@onready var TV_Node = $GreenRoom/TV_TEXTURED_FINALMAYBE
@onready var NPC_Node = $TUTORIAL_NPC_OLD
@onready var GUITAR_Node = $GreenRoom/GuitarNeck

func checkVariantFlags(variant):
	var flags = variant.flags
	
	if flags.get("HIDE_TV") == true:
		TV_Node.visible = false
	if flags.get("HIDE_NPC"):
		NPC_Node.visible = false
	if flags.get("HIDE_GUITAR"):
		GUITAR_Node.visible = false

@onready var bisection_bottom = $Player/bisection_Final_Textured/Bottom
@onready var bisection_top = $Player/bisection_Final_Textured/AnimationPlayer
@onready var opponent_top = $Opponents/blendTreeTest2
@onready var opponent_bottom = $Opponents/bisection_Final_Textured2/Bottom

# This variable is necessary because kill_and_reset() is called
# on_saw_animation_finished, which is wonky and can do double calls
var player_killed : bool = false

@onready var eyelid_shader = $"Eyelid Shader"
@onready var eyelid_rect = $"Eyelid Shader/ColorRect"
@onready var camera_shake = $Player/Head/Camera3D
@onready var player_guitar_anim : AnimationPlayer = $Stage/Guitar2/AnimationPlayer

func kill_and_reset():
	if player_killed:
		return
	
	player_killed = true
	
	report_death_to_database()
	
	set_process(false) # Don't think this actually helps but might as well keep
	
	Globals.playingEnabled = false
	Globals.currentScale = Globals.SCALES.D_MINOR
	Globals.currentLight = -1
	Player.stop_all_players()
	Opponent1.stop_all_players()
	song_manager.end_and_resolve()
	PlayerIdleAnim.stop()
	player_guitar_anim.play("duck_guitar")
	$Player/AnimationPlayer.play("playerFall")
	ChainsawHit.play()
	camera_shake.start_shake(4.0)
	await get_tree().create_timer(2).timeout
	bisection_top.play("t_Bisection")
	bisection_bottom.play("BisectionAnimation/b_Bisection")
	Globals.run_count += 1
	
func report_death_to_database():
	var http = HTTPRequest.new()
	add_child(http)
	
	var url = "https://ysadklannwrrtlyjtxqu.supabase.co/functions/v1/report_death"
	var headers = [
		"Content-Type: application/json",
		"Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InlzYWRrbGFubndycnRseWp0eHF1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzc2NTI2NTMsImV4cCI6MjA5MzIyODY1M30.FdgjNDB0LMPuqvgkRrRSljMgOEeQYU7d07vpwbc1Ai4",
		"x-game-token: Gt77CG6XZadfqAfdl6R3dMS7G4WYzSw6"
		]
	
	http.request(url, headers, HTTPClient.METHOD_POST, "{}")

@onready var opponent_guitar_anim : AnimationPlayer = $Opponents/Guitar2/AnimationPlayer

func kill_opponent_and_reset():
	set_process(false) # Don't think this actually helps but might as well keep
	$"Stage/Stage Lighting/OpponentSpotLight/Spotlight".visible = true
	
	Globals.playingEnabled = false
	Globals.currentScale = Globals.SCALES.D_MINOR
	Globals.currentLight = -1
	
	Player.stop_all_players()
	Opponent1.stop_all_players()
	song_manager.end_and_resolve()
	
	$Player/AnimationPlayer.play("look_at_opponent")
	oppponent_arm_animations.play("kill_opponent")
	opponent_guitar_anim.play("ejecto_seato_cuz")
	
	opponent_top.set_anim("t_Bisection")
	
	
	opponent_bottom.play("BisectionAnimation/b_Bisection")
	
	OpponentSawHit.play()
	
	await get_tree().create_timer(6).timeout
	
	report_winner()
	
	Transition.fade_to_scene("res://Scenes/you_win.tscn")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Globals.run_count += 1

func report_winner():
	var http = HTTPRequest.new()
	add_child(http)

	var url = "https://ysadklannwrrtlyjtxqu.supabase.co/functions/v1/report_winner"
	var headers = [
		"Content-Type: application/json",
		"Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InlzYWRrbGFubndycnRseWp0eHF1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzc2NTI2NTMsImV4cCI6MjA5MzIyODY1M30.FdgjNDB0LMPuqvgkRrRSljMgOEeQYU7d07vpwbc1Ai4",
		"x-game-token: Gt77CG6XZadfqAfdl6R3dMS7G4WYzSw6"
		]
	var body = JSON.stringify({ "name": player_name })
	
	http.request(url, headers, HTTPClient.METHOD_POST, body)

func _on_death_eyes_closed():
	Transition.fade_to_scene("res://main.tscn")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

#region Stage Entrance
func _on_stage_entrance_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		$Player/AnimationPlayer.play("hallwayToStage")
		#WalkOnLightNoise.stop()
		#StageWalkOn.stop()
		#FlickeringLight.stop()
		PlayerIdleAnim.stop()

func _on_stage_entrance_mouse_entered() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_stage_entrance_mouse_exited() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
#endregion

@onready var WalkOnLightNoise : AudioStreamPlayer3D = $Audio/SFX/WalkOnLightNoise
@onready var StageWalkOn : AudioStreamPlayer3D = $Audio/SFX/StageWalkOn
@onready var FlickeringLight : AudioStreamPlayer3D = $Audio/SFX/FlickeringLight
@onready var Chainsaw : AudioStreamPlayer3D = $Saws/Player_saw/Rotator/ImprovedArmSeperateJoint/Armature/Skeleton3D/BoneAttachment3D/sawblade_Blood/Chainsaw
@onready var ChainsawHit : AudioStreamPlayer3D = $Saws/Player_saw/Rotator/ImprovedArmSeperateJoint/Armature/Skeleton3D/BoneAttachment3D/sawblade_Blood/ChainsawHit
@onready var OpponentSawHit: AudioStreamPlayer3D = $Saws/Opponent_sawNEW/Rotator/ImprovedArmSeperateJoint/Armature/Skeleton3D/BoneAttachment3D/sawblade_Blood/ChainsawHit

#region Door Area
signal walking_to_hallway
func _on_door_area_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void: # Eliminated Extra Parameters
	if not inspecting and door_open and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		door_clicked = true
		PlayerIdleAnim.stop()
		$Player/AnimationPlayer.play("LeaveGreenRoom")
		emit_signal("walking_to_hallway")
		WalkOnLightNoise.play()
		StageWalkOn.play()
		FlickeringLight.play()
	

func _on_door_area_mouse_entered() -> void:
	if not inspecting and door_open and not door_clicked:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_door_area_mouse_exited() -> void:
	if door_open:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
#endregion

#region SSM Clicking
@onready var PaperPickUp : AudioStreamPlayer3D = $Audio/SFX/PaperPickUp
var inspecting_ssm = false
func _on_ssm_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void: #GUITAR
	if inspectedObject != GUITAR:
		return
	
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not inspecting_ssm and not animating:
			$GreenRoom/SSM/SSM_Animation.play("inspect_SSM")
			PaperPickUp.play()
			animating = true
			inspecting_ssm = true
		elif not animating: # if already inspecting
			# ------ RESET HIGLIGHTS ------
			Player.stop_all_players()
			Player.clear_highlights()
			Player.highlight_key("Q")
			Player.currentStartingString = 3
			Player.currentStartingFret = 1
			Player.currentString = 3
			Player.currentFret = 1
			# ------ RESET HIGLIGHTS ------
			$GreenRoom/SSM/SSM_Animation.play("uninspect")
			animating = true
			inspecting_ssm = false

func _on_ssm_animation_animation_finished(_anim_name: StringName) -> void:
	animating = false

func _on_ssm_mouse_entered() -> void:
	if inspectedObject == GUITAR:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_ssm_mouse_exited() -> void:
	if inspecting:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
#endregion

#region TV Clicking
func _on_tv_area_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:	
	if not game_started:
		return
	
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not inspecting and not animating:
			$"GreenRoom/TV + Stand/Television_01_4k"/TV_AnimationPlayer.play("inspect_TV")
			PlayerIdleAnim.stop()
			animating = true
			inspecting = true
			inspectedObject = TV
		elif not animating:
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
			$"GreenRoom/TV + Stand/Television_01_4k/TV_AnimationPlayer".play("uninspect")
			animating = true
			inspecting = false
			inspectedObject = null
			PlayerIdleAnim.play("idleAnimation")

func _on_tv_area_mouse_entered() -> void:
	if not game_started:
		return
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_tv_area_mouse_exited() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _on_tv_animation_player_animation_finished(_anim_name: StringName) -> void:
	animating = false
#endregion

signal RANDOMIZE_AND_START_TIMER

#region Door Knocking
func _on_green_room_door_timer_timeout() -> void:
	if Globals.IN_TUTORIAL: # Delays in case player is talking to npc
		emit_signal("RANDOMIZE_AND_START_TIMER")
		print("IN_TUTORIAL: RANDOMIZE_TIMER")
		return
	
	$GreenRoom/DoorKnocking.play()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	print("inspecting = " + str(inspecting))
	if inspecting:
		inspecting = false
		if inspectedObject == TV:
			$"GreenRoom/TV + Stand/Television_01_4k/TV_AnimationPlayer".play("break_inspect")
		elif inspectedObject == NPC:
			print("Breaking NPC Anim")
			dialogueManager.hide_dialogue()
			$Player/AnimationPlayer.play("UNINSPECT NPC")
		elif inspectedObject == GUITAR:
			if inspecting_ssm:
				inspecting_ssm = false
				$GreenRoom/SSM/SSM_Animation.play("break_inspect")
			
			$Player/AnimationPlayer.play("break_guitar_inspect")
			ResetPlayingComponents()
		
		inspectedObject = null

func _on_door_knocking_finished() -> void:
	$GreenRoom/GreenRoomDoor/AnimationPlayer.play("door open")
	$GreenRoom/GreenRoomDoor/DoorOpenSFX.play()
	door_open = true
	
func _on_door_open_animation_finished(_anim_name: StringName) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
#endregion

@onready var NameplatesAnim = $Stage/Nameplates/AnimationPlayer
@onready var DJ_Skills_Anim_Player = $Stage/dj/monsterRig_v5_DJ/AnimationPlayer
func _on_dj_animation_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == "LoadSong":
		print("LoadingSong Animation")
		song_manager.start_song("Song1")
		DJAnimationPlayer.play("wobblebabywobblebabywobble")
		DJ_Skills_Anim_Player.play("dj2")
		$Player/AnimationPlayer.play("talk_to_opponent")
	elif anim_name == "kill":
		Transition.fade_to_scene("res://main.tscn")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

#region Guitar Interactions
func _on_guitar_area_mouse_entered() -> void:
	if not game_started or inspectedObject == TV:
		return
	if not inspecting or inspectedObject == GUITAR:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_guitar_area_mouse_exited() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _on_guitar_area_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if not game_started or Globals.IN_TUTORIAL:
		return
	
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not inspecting and not animating:
			$Player/AnimationPlayer.play("INSPECT_GUITAR")
			Player.practicing = true
			Player.practiceFails = 0
			Globals.playingEnabled = true
			animating = true
			inspecting = true
			inspectedObject = GUITAR
		elif not animating and inspectedObject == GUITAR:
			if inspecting_ssm:
				$GreenRoom/SSM/SSM_Animation.play("uninspect")
				inspecting_ssm = false
			$Player/AnimationPlayer.play("UNINSPECT_GUITAR")
			animating = true
			inspecting = false
			inspectedObject = null
			ResetPlayingComponents()
#endregion

func ResetPlayingComponents():
	Player.stop_all_players()
	Player.clear_highlights()
	Player.highlight_key("Q")
	Globals.playingEnabled = false
	Globals.points = 0
	Player.practicing = false
	Player.currentStartingString = 3
	Player.currentStartingFret = 1
	Player.currentString = 3
	Player.currentFret = 1

@onready var player_arm_animations : AnimationPlayer = $Saws/Player_saw/playerArmAnimations
@onready var oppponent_arm_animations : AnimationPlayer = $Saws/Opponent_sawNEW/opponentArmAnimations

func _on_player_animation_finished(_anim_name: StringName) -> void:
	animating = false
	if _anim_name == "playerFall":
		camera_shake.stop_shake()
		# Delay (in seconds) between playerFall landing and eyelids closing
		await get_tree().create_timer(0.0).timeout
		eyelid_shader.visible = true
		eyelid_rect.close_eyes()
		eyelid_rect.eyes_closed.connect(_on_death_eyes_closed, CONNECT_ONE_SHOT)
	if _anim_name == "hallwayToStage":
		DJAnimationPlayer.play("LoadSong")
		name_entering_device.set_input_enabled(false) # idk man weird bug band-aid
		
		print("Playing Saw Setup Animations")
		player_arm_animations.play("unfold")
		oppponent_arm_animations.play("unfold")
		
		NameplatesAnim.play("setup")
		Chainsaw.play()
	
#region CCTV Cycling

@onready var TvManager : Node = $GreenRoom/TvManager
@onready var ClickSound : AudioStreamPlayer3D = $Audio/SFX/Click

func _on_next_camera_area_mouse_entered() -> void:
	if inspecting:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_next_camera_area_mouse_exited() -> void:
	if inspecting:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _on_next_camera_area_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if not game_started:
		return
	if inspecting:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			TvManager.next_camera()
			ClickSound.play()

func _on_prev_camera_area_mouse_entered() -> void:
	if inspecting:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_prev_camera_area_mouse_exited() -> void:
	if inspecting:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _on_prev_camera_area_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if not game_started:
		return
	if inspecting:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			TvManager.prev_camera()
			ClickSound.play()
#endregion

signal kill_player
signal kill_opponent

func _on_song_timer_timeout() -> void:	
	if Globals.points <= 0:
		kill_player.emit()
	else:
		# You Win!
		kill_opponent.emit()
		# Reset stuff
		Globals.playingEnabled = false
		Globals.currentScale = Globals.SCALES.D_MINOR
		Globals.currentLight = -1
		Player.stop_all_players()
		Opponent1.stop_all_players()
		song_manager.end_and_resolve()
		
		$Player/AnimationPlayer.play("look_at_opponent")
		$Saws/Opponent_Saw/Approach.play("kill_opponent")
		opponent_guitar_anim.play("ejecto_seato_cuz")
		opponent_top.set_anim("t_Bisection")
		opponent_bottom.play("BisectionAnimation/b_Bisection")
		
		OpponentSawHit.play()
		
		# Switch Scene
		await get_tree().create_timer(8).timeout
		Transition.fade_to_scene("res://Scenes/you_win.tscn")
		Globals.run_count += 1
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

#region NPC Interactions
@onready var dialogueManager = $"Managers/Dialogue Manager"

func _on_npc_area_mouse_entered() -> void:
	if not game_started or Globals.IN_TUTORIAL:
		return
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_npc_area_mouse_exited() -> void:
	if not Globals.IN_TUTORIAL:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _on_npc_area_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if not game_started or Globals.IN_TUTORIAL:
		return
	
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not inspecting and not animating:
			$Player/AnimationPlayer.play("INSPECT NPC")
			animating = true
			inspecting = true
			print("inspecting = " + str(inspecting))
			inspectedObject = NPC
		elif not animating:
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
			$Player/AnimationPlayer.play("UNINSPECT NPC")
			dialogueManager.hide_dialogue()
			animating = true
			inspecting = false
			inspectedObject = null
			PlayerIdleAnim.play("idleAnimation")
#endregion

func _on_saw_player_animation_finished(_anim_name: StringName) -> void:
	if _anim_name == "approach":
		kill_and_reset()

func _on_labDoor_animation_player_animation_finished(_anim_name: StringName) -> void:
	Transition.fade_to_scene("res://Scenes/Cave.tscn")
