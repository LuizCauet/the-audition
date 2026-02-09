extends Node

signal onTurnSwitch

enum {PLAYER, OPPONENT}
var currentTurn = null
var beat_counter := 0
var BPM := 0
var beats_per_turn := 4 * 8 # 8 bars

var Player : CharacterBody3D
var opponent = Node3D
var PlayerAnimationPlayer : AnimationPlayer
var opponentSpotlight : SpotLight3D
var playerSpotLight : SpotLight3D
var song_manager : SongManager

func _ready() -> void:
	get_tree().connect("scene_changed", Callable(self, "_on_scene_changed"))
	BeatManager.connect("beat", self._on_beat)
	load_references()
	
func _on_scene_changed() -> void:
	print("scene changed")
	Globals.playingEnabled = false
	currentTurn = null
	beat_counter = 0
	load_references()
	
func load_references():
	# Avoid Errors when loading a scene without these resources
	if has_node("/root/Main/Player"):
		Player = get_node("/root/Main/Player")
	else:
		Player = null

	if has_node("/root/Main/Opponents/Opponent 1"):
		opponent = get_node("/root/Main/Opponents/Opponent 1")
	else:
		opponent = null

	if has_node("/root/Main/Player/AnimationPlayer"):
		PlayerAnimationPlayer = get_node("/root/Main/Player/AnimationPlayer")
	else:
		PlayerAnimationPlayer = null

	if has_node("/root/Main/Stage/Stage Lighting/OpponentSpotLight/Spotlight"):
		opponentSpotlight = get_node("/root/Main/Stage/Stage Lighting/OpponentSpotLight/Spotlight")
	else:
		opponentSpotlight = null

	if has_node("/root/Main/Stage/Stage Lighting/PlayerSpotLight/Spotlight"):
		playerSpotLight = get_node("/root/Main/Stage/Stage Lighting/PlayerSpotLight/Spotlight")
	else:
		playerSpotLight = null
		
	if has_node("/root/Main/Audio/SongManager"):
		song_manager = 	get_node("/root/Main/Audio/SongManager")
	else:
		song_manager = null

signal turn_switch_warning

func _on_beat(_beat_count) -> void:
	var current_song = song_manager.get_current_song()
	#print(_beat_count)
	
	var initial_change : KeyChangeData = current_song.key_changes[0]
	
	if _beat_count < initial_change.beat: # Skip first Intro bars
		if _beat_count == initial_change.beat - 4:
			opponentSpotlight.visible = false
			playerSpotLight.visible = false
			#PlayerAnimationPlayer.play("look_at_opponent")
		return
	elif _beat_count == initial_change.beat:
		playerSpotLight.visible = true
		return

	if currentTurn == null:
		initialTurnSetup()
	
	beat_counter += 1
	if beat_counter >= beats_per_turn:
		switchTurn()
	elif beat_counter == beats_per_turn - 6:
		turn_switch_warning.emit()
	
func switchTurn():
	beat_counter = 0
	onTurnSwitch.emit()
	if currentTurn == PLAYER:
		start_opponent_turn()
	else:
		start_player_turn()
	
	# PLAYER setup but no animation/lights
func initialTurnSetup():
	print("PLAYER'S TURN")
	#opponent._start_performance()
	Globals.playingEnabled = true
	currentTurn = PLAYER
	
func start_player_turn():
	print("PLAYER'S TURN")
	Globals.playingEnabled = true
	PlayerAnimationPlayer.play("reset_looking")
	
	opponentSpotlight.visible = false
	playerSpotLight.visible = true
	
	currentTurn = PLAYER

func start_opponent_turn():
	print("OPPONENT'S TURN")
	
	Globals.playingEnabled = false
	opponent._start_performance()
	
	PlayerAnimationPlayer.play("look_at_opponent")
	Player.stop_all_players()
	
	opponentSpotlight.visible = true
	playerSpotLight.visible = false
	
	currentTurn = OPPONENT
