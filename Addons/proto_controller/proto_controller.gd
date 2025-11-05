extends CharacterBody3D

## IMPORTANT REFERENCES
@onready var head: Node3D = $Head
@onready var collider: CollisionShape3D = $Collider

# Points Tracking For Testing
@onready var ScoreLabel: Label3D = get_node("/root/Main/ScoreLabel")

@onready var DjAnimationPlayer: AnimationPlayer = get_node("/root/Main/Stage/dj/AnimationPlayer")
@onready var Song1 := get_node("/root/Main/Audio/Song1")
@onready var jumpscareSFX := get_node("/root/Main/Audio/jumpscare")
var points := 0

var player_alive := true

# Key Playing Handling Setup
var key_playing := {}
var key_bindings_D_MINOR := []
var key_bindings_D_SHARP_PHRYGIAN := []

# Move Validation, Start at Q
var currentStartingString := 3
var currentStartingFret := 1
var currentString := 3
var currentFret := 1
# Define the layout as arrays per string
var strings := {
	3: [KEY_Q, KEY_W, KEY_E, KEY_R],
	2: [KEY_A, KEY_S, KEY_D, KEY_F],
	1: [KEY_Z, KEY_X, KEY_C, KEY_V],
}

# Returns Dictionary with keys "string":int and "fret":int
func get_string_and_fret(key_code: int) -> Dictionary:
	for string_num in strings.keys():
		var index = strings[string_num].find(key_code)
		if index != -1:
			return {"string": string_num, "fret": index + 1}
	return {"string": -1, "fret": -1}

func _on_turn_switch():
	key_or_turn_switch = true
	currentString = currentStartingString
	currentFret = currentStartingFret

func _ready() -> void:
	BeatManager.connect("beat", self._on_beat)
	TurnHandler.connect("turnSwitchSignal", self._on_turn_switch)
	
	key_bindings_D_MINOR = [
	{"key": KEY_Q, "player": $IndividualNotes/D4} ,
	{"key": KEY_W, "player": $"Fail Sounds/Fail1"},
	{"key": KEY_E, "player": $"Fail Sounds/Fail1"},
	{"key": KEY_R, "player": $IndividualNotes/A4} ,
	
	{"key": KEY_A, "player": $'IndividualNotes/A#4'} ,
	{"key": KEY_S, "player": $IndividualNotes/D5} ,
	{"key": KEY_D, "player": $IndividualNotes/F5} ,
	{"key": KEY_F, "player": $IndividualNotes/G5} ,
	
	{"key": KEY_Z, "player": $IndividualNotes/A5} ,
	{"key": KEY_X, "player": $'IndividualNotes/A#5'} ,
	{"key": KEY_C, "player": $IndividualNotes/C6} ,
	{"key": KEY_V, "player": $IndividualNotes/D6}
	
	]
	
	key_bindings_D_SHARP_PHRYGIAN = [
	{"key": KEY_Q, "player": $'IndividualNotes/A#3'} ,
	{"key": KEY_W, "player": $IndividualNotes/B3},
	{"key": KEY_E, "player": $"Fail Sounds/Fail1"},
	{"key": KEY_R, "player": $'IndividualNotes/C#4'} ,
	
	{"key": KEY_A, "player": $'IndividualNotes/D#4'} ,
	{"key": KEY_S, "player": $'IndividualNotes/F#4'} ,
	{"key": KEY_D, "player": $'IndividualNotes/A#4'} ,
	{"key": KEY_F, "player": $IndividualNotes/B4} ,
	
	{"key": KEY_Z, "player": $'IndividualNotes/C#5'} ,
	{"key": KEY_X, "player": $'IndividualNotes/D#5'} ,
	{"key": KEY_C, "player": $'IndividualNotes/F#5'} ,
	{"key": KEY_V, "player": $'IndividualNotes/A#5'}
	
	]

var key_or_turn_switch = false

func _on_beat(_beat_count):
	if _beat_count == 128:
		key_or_turn_switch = true
		stop_all_players()
		currentScale = D_SHARP_PHRYGIAN

		currentStartingString = 3
		currentStartingFret = 2

		currentString = currentStartingString
		currentFret = currentStartingFret
	
	if _beat_count == 192:
		key_or_turn_switch = true
		stop_all_players()
		currentScale = D_MINOR
		currentStartingString = 3
		currentStartingFret = 1
		
		currentString = currentStartingString
		currentFret = currentStartingFret
	
func stop_all_players():
	for item in key_bindings_D_MINOR:
		item["player"].stop()
		key_playing[item["key"]] = false
	
	for item in key_bindings_D_SHARP_PHRYGIAN:
		item["player"].stop()
		key_playing[item["key"]] = false
	
func isValidMove(key_code, currentFret: int) -> bool:
	var target_string = get_string_and_fret(key_code)["string"] # 3, 2, or 1
	var target_fret = get_string_and_fret(key_code)["fret"] # 1, 2, 3, or 4
	
	if key_or_turn_switch:
		# This Assumes Current String and Current Fret are
		# 	set to the key where solos should start on key switch.
		if currentString == target_string and currentFret == target_fret:
			key_or_turn_switch = false	
			return true
		else:
			return false
	
	# Debug
	#print("\nValidating Move:")
	#print("target_string ", target_string)
	#print("target_fret ", target_fret)
	
	if target_fret == currentFret and target_string == currentString:
		# print("Valid Move: Same Key")
		return true
	elif abs(target_fret - currentFret) == target_string:
		# print("Valid Move: ", target_fret, "- ", currentFret, "== ", target_fret - currentFret)
		return true
	else:
		# print("Invalid Move ", target_fret, "- ", currentFret, "== ", target_fret - currentFret)
		return false
	

enum {D_MINOR, D_SHARP_PHRYGIAN}
var currentScale = D_MINOR

var previousKeyCode;
var previousString;
var points_to_gain = 100


func handle_key_input(binding: Dictionary):
	var key_code = binding["key"]
	var player: AudioStreamPlayer = binding["player"]
	
	if Input.is_key_pressed(key_code):
		if not key_playing.get(key_code, false):
			if isValidMove(key_code, currentFret):
				currentString = get_string_and_fret(key_code)["string"]
				
				# Diminishing returns on repetition
				if previousString == currentString or previousKeyCode == key_code:
					points_to_gain -= 10
				else: # currentString !+ prevString or prevKey != key_code
					points_to_gain = 100				
				
				previousString = currentString
				previousKeyCode = key_code
					
				player.play()
				key_playing[key_code] = true
				points += points_to_gain
				
				var key_info = get_string_and_fret(key_code)
				currentFret = key_info["fret"]
				currentString = key_info["string"]
			else: # Invalid Move
				# Reduce Points
				var randomNumber = randi_range(1, 4)
				var path = "Fail Sounds/Fail%d" % randomNumber
				var FailPlayer: AudioStreamPlayer = get_node(path)
				FailPlayer.play() # Play shitty sound
				points -= 50 # per frame held down
				
	else:
		if key_playing.get(key_code, false):
			player.stop()
			key_playing[key_code] = false

func _physics_process(delta: float) -> void:
	ScoreLabel.text = "%04d" % [points]
	if points < -1000 and player_alive:
		player_alive = false
		get_node("/root/Main").kill_and_reset()
	
	if points > 0:
		pass # Change to Green
	if points < 0:
		pass #change to red
		
	if Globals.playingEnabled:
		if currentScale == D_MINOR:
			for binding in key_bindings_D_MINOR:
				handle_key_input(binding)
		elif currentScale == D_SHARP_PHRYGIAN:
			for binding in key_bindings_D_SHARP_PHRYGIAN:
				handle_key_input(binding)
