extends CharacterBody3D

## IMPORTANT REFERENCES
@onready var head: Node3D = $Head
@onready var collider: CollisionShape3D = $Collider

# Points Tracking For Testing
@onready var ScoreLabel: Label3D = get_node("/root/Main/ScoreLabel")

@onready var DjAnimationPlayer: AnimationPlayer = get_node("/root/Main/Stage/dj/AnimationPlayer")
@onready var jumpscareSFX := get_node("/root/Main/Audio/jumpscare")
@onready var audioNode : Node3D = get_node("/root/Main/Audio")

# Guitar Buttons
@onready var guitar_neck = $"../GreenRoom/GuitarNeck"
@onready var guitar_mesh := $"../GreenRoom/GuitarNeck/Cube"
var blendshape_map := {}

var player_alive := true
var practicing := false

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

func decode_starting_key(key: KeyChangeData.starting_keys) -> Dictionary:
	match key:
		KeyChangeData.starting_keys.Q:
			return {"string": 3, "fret": 1}
		KeyChangeData.starting_keys.W:
			return {"string": 3, "fret": 2}
		KeyChangeData.starting_keys.E:
			return {"string": 3, "fret": 3}
		KeyChangeData.starting_keys.R:
			return {"string": 3, "fret": 4}
	return {}

func _on_turn_switch():
	print("Turn Switch")
	key_or_turn_switch = true
	currentString = currentStartingString
	currentFret = currentStartingFret

func _ready() -> void:
	BeatManager.connect("beat", self._on_beat)
	TurnHandler.connect("onTurnSwitch", self._on_turn_switch)
	
	var mesh = guitar_mesh.mesh
	for i in mesh.get_blend_shape_count():
		var button_name = mesh.get_blend_shape_name(i)
		blendshape_map[button_name] = i
	
	# Musical Key To Player Bindings
	
	key_bindings_D_MINOR = [
	{"key": KEY_Q, "player": audioNode.get_node("IndividualNotes/D4")} ,
	{"key": KEY_W, "player": audioNode.get_node("IndividualNotes/E4")},
	{"key": KEY_E, "player": audioNode.get_node("IndividualNotes/G4")},
	{"key": KEY_R, "player": audioNode.get_node("IndividualNotes/A4")} ,
	
	{"key": KEY_A, "player": audioNode.get_node("IndividualNotes/A#4")} ,
	{"key": KEY_S, "player": audioNode.get_node("IndividualNotes/D5")} ,
	{"key": KEY_D, "player": audioNode.get_node("IndividualNotes/F5")} ,
	{"key": KEY_F, "player": audioNode.get_node("IndividualNotes/G5")} ,
	
	{"key": KEY_Z, "player": audioNode.get_node("IndividualNotes/A5")} ,
	{"key": KEY_X, "player": audioNode.get_node("IndividualNotes/A#5")} ,
	{"key": KEY_C, "player": audioNode.get_node("IndividualNotes/C6")} ,
	{"key": KEY_V, "player": audioNode.get_node("IndividualNotes/D6")}
	
	]
	
	key_bindings_D_SHARP_PHRYGIAN = [
	{"key": KEY_Q, "player": audioNode.get_node("IndividualNotes/A#3")} ,
	{"key": KEY_W, "player": audioNode.get_node("IndividualNotes/B3")},
	{"key": KEY_E, "player": audioNode.get_node("Fail Sounds/Fail1")},
	{"key": KEY_R, "player": audioNode.get_node("IndividualNotes/C#4")} ,
	
	{"key": KEY_A, "player": audioNode.get_node("IndividualNotes/D#4")} ,
	{"key": KEY_S, "player": audioNode.get_node("IndividualNotes/F#4")} ,
	{"key": KEY_D, "player": audioNode.get_node("IndividualNotes/A#4")} ,
	{"key": KEY_F, "player": audioNode.get_node("IndividualNotes/B4")} ,
	
	{"key": KEY_Z, "player": audioNode.get_node("IndividualNotes/C#5")} ,
	{"key": KEY_X, "player": audioNode.get_node("IndividualNotes/D#5")} ,
	{"key": KEY_C, "player": audioNode.get_node("IndividualNotes/F#5")} ,
	{"key": KEY_V, "player": audioNode.get_node("IndividualNotes/A#5")}
	
	]

var key_or_turn_switch = false

@onready var song_manager : SongManager = 	$"../Audio/SongManager"

var currentKeyChangeIndex : int = 0

func _on_beat(_beat_count):
	var song = song_manager.get_current_song()
	if song == null:
		return
		
	var key_changes = song.key_changes
	
	if currentKeyChangeIndex >= key_changes.size():
		return
	
	var next_change : KeyChangeData = key_changes[currentKeyChangeIndex]
	
	if _beat_count == next_change.beat: # Key Switch
		print("Key Change!")
		key_or_turn_switch = true
		stop_all_players()
		Globals.currentScale = next_change.scale
		print("Scale changed to " + str(next_change.scale))
		var new_string_and_fret : Dictionary = decode_starting_key(next_change.starting_key)
		
		currentStartingString = new_string_and_fret["string"]
		currentStartingFret = new_string_and_fret["fret"]
		currentString = currentStartingString
		currentFret = currentStartingFret
		
		print("new starting string = " + str(currentStartingString))
		print("new starting fret = " + str(currentStartingFret))
		
		currentKeyChangeIndex += 1
	
func stop_all_players():
	for item in key_bindings_D_MINOR:
		item["player"].stop()
		key_playing[item["key"]] = false
	
	for item in key_bindings_D_SHARP_PHRYGIAN:
		item["player"].stop()
		key_playing[item["key"]] = false
	
# Pressing/Releasing Guitar Buttons	
var key_to_shape := {
	KEY_Q: "Q",
	KEY_W: "W",
	KEY_E: "E",
	KEY_R: "R",

	KEY_A: "A",
	KEY_S: "S",
	KEY_D: "D",
	KEY_F: "F",

	KEY_Z: "Z",
	KEY_X: "X",
	KEY_C: "C",
	KEY_V: "V",}

func press_button(shape_name: String):
	var index = blendshape_map.get(shape_name, -1)
	if index != -1:
		guitar_mesh.set_blend_shape_value(index, 1.0)

func release_button(shape_name: String):
	var index = blendshape_map.get(shape_name, -1)
	if index != -1:
		guitar_mesh.set_blend_shape_value(index, 0.0)

# Highlighting Next Moves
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

var highlighted : Array[String] = []

func highlight_valid_moves(key_pressed: String):
	if not TutorialManager.started:
		return
	clear_highlights()

	if not valid_move_map.has(key_pressed):
		return

	var valid_moves = valid_move_map[key_pressed]

	for key in valid_moves:
		highlight_key(key)
		highlighted.append(key)

func clear_highlights():
	for key in valid_move_map.keys():
		var hl = guitar_neck.get_node_or_null("%s_HL" % key)
		if hl:
			hl.visible = false


func highlight_key(key_name):
	guitar_neck.get_node("%s_HL" % key_name).visible = true

func clear_highlight(key_name):
	guitar_neck.get_node("%s_HL" % key_name).visible = false

var recentKeys = []	  # For Catching Repeated Sequences

func isValidMove(key_code) -> bool:
	var target_string = get_string_and_fret(key_code)["string"] # 3, 2, or 1
	var target_fret = get_string_and_fret(key_code)["fret"] # 1, 2, 3, or 4
	
	if key_or_turn_switch:
		# This Assumes Current String and Current Fret are
		# 	set to the key where solos should start on key switch.
		if currentString == target_string and currentFret == target_fret:
			key_or_turn_switch = false
			recentKeys.append(key_code)
			if len(recentKeys) > 8:
				recentKeys.pop_front()
				
			return true
		else:
			return false
	
	# Debug
	#print("\nValidating Move:")
	#print("target_string ", target_string)
	#print("target_fret ", target_fret)
	
	if target_fret == currentFret and target_string == currentString:
		# print("Valid Move: Same Key")
		recentKeys.append(key_code)
		if len(recentKeys) > 8:
			recentKeys.pop_front()
		
		return true
	elif abs(target_fret - currentFret) == target_string:
		# print("Valid Move: ", target_fret, "- ", currentFret, "== ", target_fret - currentFret)
		recentKeys.append(key_code)
		if len(recentKeys) > 8:
			recentKeys.pop_front()
			
		return true
	else:
		# print("Invalid Move ", target_fret, "- ", currentFret, "== ", target_fret - currentFret)
		return false
	

# Keys
var previousKeyCode;
var previousString;
var points_to_gain = 100
var practiceFails = 0
@onready var TutorialManager = $"../Managers/Tutorial Manager"

func handle_key_input(binding: Dictionary):
	var key_code = binding["key"]
	var player: AudioStreamPlayer = binding["player"]
	
	if Input.is_key_pressed(key_code):
		if not key_playing.get(key_code, false):
			if isValidMove(key_code):
				
				currentString = get_string_and_fret(key_code)["string"]
				
				# Press Button
				press_button(key_to_shape[key_code])
				
				if practicing:
					highlight_valid_moves(key_to_shape[key_code])
					points_to_gain = 0
				# Diminishing returns on repetition
				elif previousString == currentString or previousKeyCode == key_code:
					points_to_gain -= 10
				else: # currentString != prevString or prevKey != key_code
					points_to_gain = 100
					if isPlayerLooping():
						points_to_gain = 0		
				
				previousString = currentString
				previousKeyCode = key_code
					
				player.play()
				key_playing[key_code] = true
				if Globals.points + points_to_gain >= 5000:
					Globals.points = 5000
				else:
					Globals.points += points_to_gain
				
				var key_info = get_string_and_fret(key_code)
				currentFret = key_info["fret"]
				currentString = key_info["string"]
			else: # Invalid Move
				# Feedback
				var randomNumber = randi_range(1, 4)
				var path = "../Audio/Fail Sounds/Fail%d" % randomNumber
				var FailPlayer: AudioStreamPlayer = get_node(path)
				press_button(key_to_shape[key_code])
				FailPlayer.play() # Play shitty sound
				# Punishment
				if practicing:
					key_playing[key_code] = true # For pressing animation
					practiceFails += 1
					if practiceFails >= 3:
						practiceFails = 0
						TutorialManager.start()
				else:
					Globals.points -= 50 # per frame held down
				
	else:
		if key_playing.get(key_code, false):
			player.stop()
			key_playing[key_code] = false
			# Release Physical Button
			release_button(key_to_shape[key_code])

# Only detects 4 key loops for now
func isPlayerLooping() -> bool:
	if len(recentKeys) < 8:
		return false
	
	var firstHalf = recentKeys.slice(0, 4)
	var secondHalf = recentKeys.slice(4, 8)
	
	if firstHalf == secondHalf:
		print("Player is a lazy looper")
		return true
	else:
		return false

func _physics_process(_delta: float) -> void:
	ScoreLabel.text = "%04d" % [Globals.points]
	if Globals.points < -5000 and player_alive:
		player_alive = false
		get_node("/root/Main").kill_and_reset()
		
	if Globals.playingEnabled:
		if Globals.currentScale == Globals.SCALES.D_MINOR:
			for binding in key_bindings_D_MINOR:
				handle_key_input(binding)
		elif Globals.currentScale == Globals.SCALES.D_SHARP_PHRYGIAN:
			for binding in key_bindings_D_SHARP_PHRYGIAN:
				handle_key_input(binding)
