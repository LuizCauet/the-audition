extends Node3D

@export var fail_rate : float
@export var notes_per_bar : int
@export var string_change_bias : float

var failPlayers : Array
var key_to_player_D_MINOR: Dictionary
var key_to_player_D_SHARP_PHRYGIAN: Dictionary
var audioNode : Node3D

#   1  2  3  4
# 3 Q  W  E  R
# 2 A  S  D  F
# 1 Z  X  C  V

func _ready() -> void:
	_pre_perform()
	
	GlobalCrowdManager.connect("start_crowd_idle", Callable(self, "_on_BGM_stop"))
	BeatManager.connect("beat", Callable(self, "_on_beat"))
	audioNode = get_node("/root/Main/Audio")
	
	failPlayers = [
		audioNode.get_node("Fail Sounds/Fail1"),
		audioNode.get_node("Fail Sounds/Fail2"),
		audioNode.get_node("Fail Sounds/Fail3"),
		audioNode.get_node("Fail Sounds/Fail4")
		]
	
	key_to_player_D_MINOR = {
	"Q" : audioNode.get_node("IndividualNotes/D4") ,
	"W" : audioNode.get_node("Fail Sounds/Fail1") ,
	"E" : audioNode.get_node("Fail Sounds/Fail1") ,
	"R" : audioNode.get_node("IndividualNotes/A4") ,
	
	"A" : audioNode.get_node("IndividualNotes/A#4") ,
	"S" : audioNode.get_node("IndividualNotes/D5") ,
	"D" : audioNode.get_node("IndividualNotes/F5") ,
	"F" : audioNode.get_node("IndividualNotes/G5") ,
	
	"Z" : audioNode.get_node("IndividualNotes/A5") ,
	"X" : audioNode.get_node("IndividualNotes/A#5") ,
	"C" : audioNode.get_node("IndividualNotes/C6") ,
	"V" : audioNode.get_node("IndividualNotes/D6")
	}
	
	key_to_player_D_SHARP_PHRYGIAN = {
	"Q" : audioNode.get_node("IndividualNotes/A#3") ,
	"W" : audioNode.get_node("IndividualNotes/B3") ,
	"E" : audioNode.get_node("Fail Sounds/Fail1") ,
	"R" : audioNode.get_node("IndividualNotes/C#4") ,
	
	"A" : audioNode.get_node("IndividualNotes/D#4") ,
	"S" : audioNode.get_node("IndividualNotes/F#4") ,
	"D" : audioNode.get_node("IndividualNotes/A#4") ,
	"F" : audioNode.get_node("IndividualNotes/B4") ,
	
	"Z" : audioNode.get_node("IndividualNotes/C#5") ,
	"X" : audioNode.get_node("IndividualNotes/D#5") ,
	"C" : audioNode.get_node("IndividualNotes/F#5") ,
	"V" : audioNode.get_node("IndividualNotes/A#5")
	}
	
var note_map = { 
	"Q" : {"string": 3, "fret": 1},
	"W" : {"string": 3, "fret": 2},
	"E" : {"string": 3, "fret": 3},
	"R" : {"string": 3, "fret": 4},
	
	"A" : {"string": 2, "fret": 1},
	"S" : {"string": 2, "fret": 2},
	"D" : {"string": 2, "fret": 3},
	"F" : {"string": 2, "fret": 4},
	
	"Z" : {"string": 1, "fret": 1},
	"X" : {"string": 1, "fret": 2},
	"C" : {"string": 1, "fret": 3},
	"V" : {"string": 1, "fret": 4}
	}
var valid_move_map = {
	"Q" : ["R", "D", "X"],
	"W" : ["F", "Z", "C"],
	"E" : ["A", "X", "V"],
	"R" : ["Q", "S", "C"],
	
	"A" : ["R", "D", "X"],
	"S" : ["F", "Z", "C"],
	"D" : ["A", "X", "V"],
	"F" : ["Q", "S", "C"],
	
	"Z" : ["R", "D", "X"],
	"X" : ["F", "Z", "C"],
	"C" : ["A", "X", "V"],
	"V" : ["Q", "S", "C"],
}

var pre_performing = true
var performing := false
var startingKey : String = "Q"
var currentKey : String

var previousPlayer : AudioStreamPlayer
var currentPlayer : AudioStreamPlayer

var light_to_starting_key = Globals.light_to_starting_key

func _start_performance():
	
	performing = true
	beat_counter = 0
	startingKey = light_to_starting_key[Globals.currentLight]
	
	# Play first note
	if Globals.currentScale == Globals.SCALES.D_MINOR:
		currentPlayer = key_to_player_D_MINOR[startingKey]
	if Globals.currentScale == Globals.SCALES.D_SHARP_PHRYGIAN:
		currentPlayer = key_to_player_D_SHARP_PHRYGIAN[startingKey]
	
	currentKey = startingKey
	currentPlayer.play()
	if Globals.points + 100 >= 9999:
		Globals.points = 9999
	else:
		Globals.points += 100
	

var beat_counter = 0
var beats_per_bar = 4
var bars_per_turn = 8

func _on_beat(_beat_count):
	if not performing:
		return 
	
	beat_counter += 1
		
	if (beat_counter - 1) % 2:
		var random = randf()
		if random < fail_rate:
			playInvalidMove()
			if Globals.points + 50 >= 5000:
				Globals.points = 5000
			else:
				Globals.points += 100
		else:
			playValidMove()
			Globals.points -= 100
		
		if beat_counter >= (bars_per_turn * beats_per_bar):
			performing = false
			stop_all_players()
			currentKey = ""

func playValidMove():
	var next : String
	var possible_moves : Array
	
	if not currentKey: # First note
		next = startingKey
	else:
		possible_moves = valid_move_map[currentKey]
		next = possible_moves.pick_random()
	
	# Stop previous audio
	if currentPlayer:
		currentPlayer.stop()
	previousPlayer = currentPlayer
	
	# Select correct audio player
	if Globals.currentScale == Globals.SCALES.D_MINOR:
		currentPlayer = key_to_player_D_MINOR[next]
	elif Globals.currentScale == Globals.SCALES.D_SHARP_PHRYGIAN:
		currentPlayer = key_to_player_D_SHARP_PHRYGIAN[next]
	
	currentPlayer.play()
	currentKey = next
	

	anim_name = "play_%s" % [next]
	
	if not OpponentAnim.has_animation(anim_name):
		push_warning("Missing animation: " + anim_name)
		return
	
	lastKey = currentKey
	$"../blendTreeTest2".set_anim(anim_name)
	print("Playing anim: %s" % anim_name)
		
func playInvalidMove():
	currentPlayer.stop()
	var chosenFailSound : AudioStreamPlayer = failPlayers.pick_random()
	#print("Playing Invalid Move")
	chosenFailSound.play()

func stop_all_players():
	for key in key_to_player_D_MINOR.keys():
		key_to_player_D_MINOR[key].stop()
	
	for key in key_to_player_D_SHARP_PHRYGIAN.keys():
		key_to_player_D_SHARP_PHRYGIAN[key].stop()
	
# Tutorial Pre_Performance
@onready var OpponentAnim = $"../blendTreeTest2/AnimationPlayer"
var lastKey = ""

func _pre_perform():
	await get_tree().create_timer(2).timeout # Node Setup Time
	while(true):
		if not pre_performing:
			print("no more pre performing")
			return
		press_random_valid_key()
		await get_tree().create_timer(0.5).timeout

var anim_name : String

func press_random_valid_key():
	# First key: use startingKey
	if currentKey == "" or currentKey == null:
		currentKey = startingKey
		anim_name = "play_%s" % [currentKey]
		$"../blendTreeTest2".set_anim(anim_name)
		return
		
	var possible_moves : Array = valid_move_map.get(currentKey, [])
	if possible_moves.is_empty():
		return
		
	var next_key : String = possible_moves.pick_random()
	
	# Build animation name
	anim_name = "play_%s" % [next_key]
	
	if not OpponentAnim.has_animation(anim_name):
		push_warning("Missing animation: " + anim_name)
		return
		
	lastKey = currentKey
	$"../blendTreeTest2".set_anim(anim_name)
	currentKey = next_key
	print("set curAnim to %s", anim_name)
	#print("playing anim: " + anim_name)
	#OpponentAnim.play(anim_name)
	
	#await OpponentAnim.animation_finished
	
func _on_BGM_stop():
	pre_performing = false

var opponent_alive = true
func _process(_delta: float) -> void:
	if Globals.points >= 5000 and opponent_alive:
		opponent_alive = false
		get_node("/root/Main").kill_opponent_and_reset()
