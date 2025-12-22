# Mostly Clicks & Animations
extends Node3D

# PLACEHOLDER to prevent clicking through main menu
var game_started = false
# -----


var animating = false
var inspecting = false
var inspectedObject
enum {SSM, TV}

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

func _ready():
	Globals.points = 0
	
	# Register BGMs with singleton, make sure paths are correct
	BGMManager.register_bgms([
		$Audio/"BGM 78",
		$Audio/"BGM techno",
	])

	BGMManager.play_next_bgm()
	
	# Load Venue Props
	var chosenVariant : VariantResource = VenueManager.apply_new_variant(PropsContainer)
	checkVariantFlags(chosenVariant)

@onready var TV_Node = $GreenRoom/TV_TEXTURED_FINALMAYBE
func checkVariantFlags(variant):
	var flags = variant.flags
	
	if flags.get("HIDE_TV") == true:
		TV_Node.visible = false

func kill_and_reset():
	Globals.playingEnabled = false
	Globals.currentScale = Globals.SCALES.D_MINOR
	Globals.currentLight = -1
	Player.stop_all_players()
	Opponent1.stop_all_players()
	song_manager.end_and_resolve()
	DJAnimationPlayer.play("kill")
	jumpscare.play()

# Stage Entrance
func _on_stage_entrance_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		# Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		$Player/AnimationPlayer.play("hallwayToStage")
		#WalkOnLightNoise.stop()
		#StageWalkOn.stop()
		#FlickeringLight.stop()
		PlayerIdleAnim.stop()

func _on_stage_entrance_mouse_entered() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_stage_entrance_mouse_exited() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

@onready var WalkOnLightNoise : AudioStreamPlayer3D = $Audio/SFX/WalkOnLightNoise
@onready var StageWalkOn : AudioStreamPlayer3D = $Audio/SFX/StageWalkOn
@onready var FlickeringLight : AudioStreamPlayer3D = $Audio/SFX/FlickeringLight

# Door Area
func _on_door_area_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void: # Eliminated Extra Parameters
	if not inspecting and door_open and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		door_clicked = true
		PlayerIdleAnim.stop()
		$Player/AnimationPlayer.play("LeaveGreenRoom")
		WalkOnLightNoise.play()
		StageWalkOn.play()
		FlickeringLight.play()
	

func _on_door_area_mouse_entered() -> void:
	if not inspecting and door_open and not door_clicked:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_door_area_mouse_exited() -> void:
	if door_open:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

@onready var PaperPickUp : AudioStreamPlayer3D = $Audio/SFX/PaperPickUp

# SSM Clicking
var inspecting_ssm = false
func _on_ssm_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if not inspecting:
		return
	
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not inspecting_ssm and not animating:
			$GreenRoom/SSM/SSM_Animation.play("inspect_SSM")
			PaperPickUp.play()
			animating = true
			inspecting_ssm = true
			inspectedObject = SSM
		elif not animating: # if already inspecting
			#PaperPickUp.play()
			$GreenRoom/SSM/SSM_Animation.play("uninspect")
			animating = true
			inspecting_ssm = false

func _on_ssm_animation_animation_finished(_anim_name: StringName) -> void:
	animating = false

func _on_ssm_mouse_entered() -> void:
	if inspecting:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_ssm_mouse_exited() -> void:
	if inspecting:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

# TV Clicking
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
	

# Door Knocking
func _on_green_room_door_timer_timeout() -> void:
	$GreenRoom/DoorKnocking.play()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if inspecting:
		inspecting = false
		if inspectedObject == TV:
			$"GreenRoom/TV + Stand/Television_01_4k/TV_AnimationPlayer".play("break_inspect")
			inspectedObject = null
		elif inspectedObject == SSM:
			if inspecting_ssm:
				inspecting_ssm = false
				inspectedObject = null
				$GreenRoom/SSM/SSM_Animation.play("break_inspect")
			
			$Player/AnimationPlayer.play("break_guitar_inspect")
			inspectedObject = null
			Player.stop_all_players()
			Player.clear_highlights()
			Player.highlight_key("Q")
			ResetPlayingComponents()

func _on_door_knocking_finished() -> void:
	$GreenRoom/GreenRoomDoor/AnimationPlayer.play("door open")
	$GreenRoom/GreenRoomDoor/DoorOpenSFX.play()
	door_open = true
	
func _on_door_open_animation_finished(_anim_name: StringName) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_dj_animation_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == "LoadSong":
		print("LoadingSong Animation")
		song_manager.start_song("Song1")
		DJAnimationPlayer.play("wobblebabywobblebabywobble")
	elif anim_name == "kill":
		Transition.fade_to_scene("res://main.tscn")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_guitar_area_mouse_entered() -> void:
	if not game_started:
		return
	if inspectedObject == TV:
		return
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_guitar_area_mouse_exited() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _on_guitar_area_input_event(_camera: Node, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if not game_started:
		return
	
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not inspecting and not animating:
			$Player/AnimationPlayer.play("INSPECT_GUITAR")
			Player.practicing = true
			Globals.playingEnabled = true
			animating = true
			inspecting = true
			inspectedObject = SSM
		elif not animating and inspectedObject == SSM: # SPAGHETTI: SSM Actually means Guitar here
			if inspecting_ssm:
				$GreenRoom/SSM/SSM_Animation.play("uninspect")
				inspecting_ssm = false
			$Player/AnimationPlayer.play("UNINSPECT_GUITAR")
			animating = true
			inspecting = false
			inspectedObject = null
			Player.clear_highlights()
			Player.highlight_key("Q")
			ResetPlayingComponents()

func ResetPlayingComponents():
	Globals.playingEnabled = false
	Globals.points = 0
	Player.practicing = false
	Player.currentStartingString = 3
	Player.currentStartingFret = 1
	Player.currentString = 3
	Player.currentFret = 1

func _on_player_animation_finished(_anim_name: StringName) -> void:
	animating = false
	print("finished animation: " + _anim_name)
	if _anim_name == "hallwayToStage":
		DJAnimationPlayer.play("LoadSong")


# CCTV Cycling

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



@onready var ScoreLabel: Label3D = get_node("/root/Main/ScoreLabel")

func _on_song_timer_timeout() -> void:
	ScoreLabel.text = "00:00:00:00"
	
	if Globals.points <= 0:
		kill_and_reset()
	else:
		# You Win!
		# Reset stuff
		Globals.playingEnabled = false
		Globals.currentScale = Globals.SCALES.D_MINOR
		Globals.currentLight = -1
		Player.stop_all_players()
		Opponent1.stop_all_players()
		song_manager.end_and_resolve()
		# Switch Scene
		Transition.fade_to_scene("res://Scenes/you_win.tscn")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
