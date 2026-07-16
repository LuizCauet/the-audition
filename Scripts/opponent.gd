extends Node3D

enum OpponentMode { SIMPLE_RANDOM, GA_MODE, GA_CONSTRAINED }
@export var opponent_mode: OpponentMode = OpponentMode.SIMPLE_RANDOM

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
	
	# Create the timer used by GA playback modes (not started until _start_performance)
	ga_tick_timer = Timer.new()
	ga_tick_timer.one_shot = false
	add_child(ga_tick_timer)
	ga_tick_timer.connect("timeout", Callable(self, "_on_ga_tick"))

	# HTTPRequest node for triggering the GA API (fire-and-forget)
	_ga_http = HTTPRequest.new()
	add_child(_ga_http)
	_ga_http.connect("request_completed", Callable(self, "_on_ga_http_completed"))

	# Separate HTTPRequest node for health polling (avoids conflicts with generate requests)
	_ga_health_http = HTTPRequest.new()
	add_child(_ga_health_http)
	_ga_health_http.connect("request_completed", Callable(self, "_on_health_completed"))

	# Start the FastAPI server in the background using the project venv
	_start_ga_server()

	# Listen for turn switches so we can kick off GA during the player's turn
	TurnHandler.connect("onTurnSwitch", Callable(self, "_on_turn_switch"))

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

	# Poll /health until the server is ready, then fire the first generate request
	_poll_server_health()
	
	var mesh = guitar_mesh.mesh
	for i in mesh.get_blend_shape_count():
		var button_name = mesh.get_blend_shape_name(i)
		blendshape_map[button_name] = i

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

# GA playback state
var ga_genome: Array = []
var ga_event_idx: int = 0
var ga_duration_countdown: int = 0
var ga_tick_timer: Timer
var note_to_key := {0:"Q",1:"W",2:"E",3:"R",4:"A",5:"S",6:"D",7:"F",8:"Z",9:"X",10:"C",11:"V"}

# GA HTTP request node (fire-and-forget — no response handling needed)
var _ga_http: HTTPRequest
var _ga_health_http: HTTPRequest
var _key_to_note_idx := {"Q":0, "W":1, "E":2, "R":3, "A":4, "S":5, "D":6, "F":7, "Z":8, "X":9, "C":10, "V":11}

func _start_performance():
	
	performing = true
	beat_counter = 0
	startingKey = light_to_starting_key[Globals.currentLight]
	
	if opponent_mode == OpponentMode.SIMPLE_RANDOM:
		# Original behaviour: play first note immediately, rest handled by _on_beat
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
	else:
		# GA modes: load genome JSON and play via 16th-note timer
		var genome_file = "best_genome_constrained.json" if opponent_mode == OpponentMode.GA_CONSTRAINED else "best_genome.json"
		var genome_path = "res://Hendrix Engine/Genetic Algorithm/output/" + genome_file
		var file = FileAccess.open(genome_path, FileAccess.READ)
		var constrained_mode := opponent_mode == OpponentMode.GA_CONSTRAINED
		var ga_mode_name := "CONSTRAINED" if constrained_mode else "UNCONSTRAINED"
		if file != null:
			var parsed = JSON.parse_string(file.get_as_text())
			file.close()
			if parsed != null and parsed.has("genome"):
				ga_genome = parsed["genome"]
				print("[Opponent] Using %s GA genome (%d events): " % [ga_mode_name, ga_genome.size()], ga_genome)
			else:
				push_warning("GA genome JSON invalid, using fallback.")
				ga_genome = _generate_fallback_genome(startingKey, constrained_mode)
				print("[Opponent] Using %s GA FALLBACK genome (JSON invalid, %d events): " % [ga_mode_name, ga_genome.size()], ga_genome)
		else:
			push_warning("GA genome not ready yet, using fallback: " + genome_path)
			ga_genome = _generate_fallback_genome(startingKey, constrained_mode)
			print("[Opponent] Using %s GA FALLBACK genome (file missing, %d events): " % [ga_mode_name, ga_genome.size()], ga_genome)
		ga_event_idx = 0
		ga_duration_countdown = 0
		currentKey = startingKey
		ga_tick_timer.wait_time = 60.0 / BeatManager.BPM / 4.0
		ga_tick_timer.start()
		_ga_play_current_event()
	

var beat_counter = 0
var beats_per_bar = 4
var bars_per_turn = 8

func _on_beat(_beat_count):
	# GA modes handle their own timing via ga_tick_timer
	if opponent_mode != OpponentMode.SIMPLE_RANDOM:
		return
	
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

# ---------------------------------------------------------------------------
# GA playback
# ---------------------------------------------------------------------------

func _on_ga_tick():
	if ga_duration_countdown > 0:
		ga_duration_countdown -= 1
		return
	ga_event_idx += 1
	if ga_event_idx >= ga_genome.size():
		ga_tick_timer.stop()
		performing = false
		stop_all_players()
		currentKey = ""
		return
	_ga_play_current_event()

func _ga_play_current_event():
	var event = ga_genome[ga_event_idx]
	var note: int = int(event[0])
	var duration: int = int(event[1])
	ga_duration_countdown = duration - 1  # current tick counts as 1
	
	if note == 12:  # rest — stop audio, no animation, no point deduction
		if currentPlayer:
			currentPlayer.stop()
		return
	
	var key: String = note_to_key[note]
	if currentPlayer:
		currentPlayer.stop()
	
	if Globals.currentScale == Globals.SCALES.D_MINOR:
		currentPlayer = key_to_player_D_MINOR[key]
	elif Globals.currentScale == Globals.SCALES.D_SHARP_PHRYGIAN:
		currentPlayer = key_to_player_D_SHARP_PHRYGIAN[key]
	
	currentPlayer.play()
	currentKey = key
	
	anim_name = "play_%s" % [key]
	if OpponentAnim.has_animation(anim_name):
		lastKey = currentKey
		$"../blendTreeTest2".set_anim(anim_name)
	else:
		push_warning("Missing animation: " + anim_name)
	
	# Deduct points only on non-rest notes (halved vs SIMPLE_RANDOM to compensate for higher note density)
	Globals.points -= 50
	
# ---------------------------------------------------------------------------
# GA server management
# ---------------------------------------------------------------------------

func _start_ga_server() -> void:
	if opponent_mode == OpponentMode.SIMPLE_RANDOM:
		return  # Server not needed in simple random mode
	# Reuse existing server process across scene reloads
	if Globals.ga_server_pid != -1 and OS.is_process_running(Globals.ga_server_pid):
		print("GA server already running, PID: ", Globals.ga_server_pid)
		return
	var project_root: String = ProjectSettings.globalize_path("res://")
	var python_path: String = project_root + "Hendrix Engine/.venv/Scripts/python.exe"
	var script_path: String = project_root + "Hendrix Engine/Genetic Algorithm/api.py"
	Globals.ga_server_pid = OS.create_process(python_path, [script_path])
	if Globals.ga_server_pid == -1:
		push_warning("GA server: failed to start. Check venv path: " + python_path)
	else:
		print("GA server started, PID: ", Globals.ga_server_pid)


func _generate_fallback_genome(starting_key_str: String, constrained: bool) -> Array:
	# Instant GDScript fallback that mirrors the selected GA mode.
	# Used when the GA JSON isn't ready yet at opponent turn start.
	var genome: Array = []
	var total_beats: int = 0
	var max_beats: int = 128
	var rest_chance: float = 0.15
	var dur_choices: Array = [1, 2, 3, 4]
	var current: String = starting_key_str
	var all_keys: Array = ["Q", "W", "E", "R", "A", "S", "D", "F", "Z", "X", "C", "V"]
	while total_beats < max_beats:
		var remaining: int = max_beats - total_beats
		var dur: int = dur_choices.pick_random()
		if dur > remaining:
			dur = remaining
		if randf() < rest_chance:
			genome.append([12, dur])  # REST — current key unchanged
		else:
			if constrained:
				genome.append([_key_to_note_idx.get(current, 0), dur])
				var moves: Array = valid_move_map.get(current, [])
				if not moves.is_empty():
					current = moves.pick_random()
			else:
				var random_key: String = all_keys.pick_random()
				genome.append([_key_to_note_idx.get(random_key, 0), dur])
		total_beats += dur
	return genome


func _trigger_ga_request() -> void:
	if opponent_mode == OpponentMode.SIMPLE_RANDOM:
		return
	var starting_key_idx: int = _key_to_note_idx.get(light_to_starting_key.get(Globals.currentLight, "Q"), 0)
	var constrained_mode: bool = opponent_mode == OpponentMode.GA_CONSTRAINED
	var constrained_param: String = "true" if constrained_mode else "false"
	var url: String = "http://127.0.0.1:8000/generate?starting_key=%d&constrained=%s" % [starting_key_idx, constrained_param]
	_ga_http.cancel_request()
	var err = _ga_http.request(url, [], HTTPClient.METHOD_POST, "")
	if err != OK:
		push_warning("GA HTTP request failed to send, error code: %d" % err)
	else:
		var ga_mode_name := "CONSTRAINED" if constrained_mode else "UNCONSTRAINED"
		print("GA request fired (%s) for starting_key %d" % [ga_mode_name, starting_key_idx])


func _on_ga_http_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		push_warning("[GA] HTTP request failed (result=%d). Is the server running?" % result)
		return
	print("[GA] Server responded %d: %s" % [response_code, body.get_string_from_utf8()])


func _poll_server_health() -> void:
	if opponent_mode == OpponentMode.SIMPLE_RANDOM:
		return
	print("[GA] Polling server health...")
	_ga_health_http.cancel_request()
	_ga_health_http.request("http://127.0.0.1:8000/health")


func _on_health_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	print("[GA] Health poll result=%d, response_code=%d" % [result, response_code])
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200:
		print("[GA] Server is ready. Firing first generate request.")
		_trigger_ga_request()
	else:
		# Server not ready yet — wait 2s and try again
		await get_tree().create_timer(2.0).timeout
		_poll_server_health()


func _on_turn_switch() -> void:
	# TurnHandler emits onTurnSwitch *before* flipping currentTurn.
	# So when currentTurn == OPPONENT at the time of the signal, we are
	# switching TO the player turn — the right moment to start generating.
	if TurnHandler.currentTurn == TurnHandler.OPPONENT:
		_trigger_ga_request()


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
	
	release_button(currentKey)
	lastKey = currentKey
	$"../blendTreeTest2".set_anim(anim_name)
	press_button(next_key)
	currentKey = next_key
	#print("playing anim: " + anim_name)
	#OpponentAnim.play(anim_name)
	
	#await OpponentAnim.animation_finished

@onready var guitar_mesh = $"../Guitar2/Guitar"
var blendshape_map = {}

var key_to_blendshape := {
	"Q": "Key 3",
	"W": "Key 6",
	"E": "Key 9",
	"R": "Key 12",
	"A": "Key 2",
	"S": "Key 5",
	"D": "Key 8",
	"F": "Key 11",
	"Z": "Key 1",
	"X": "Key 4",
	"C": "Key 7",
	"V": "Key 10",
}

func press_button(shape_name: String):
	await get_tree().create_timer(0.1).timeout
	var blend_name = key_to_blendshape.get(shape_name, shape_name)
	var index = blendshape_map.get(blend_name, -1)
	if index != -1:
		guitar_mesh.set_blend_shape_value(index, 1.0)

func release_button(shape_name: String):
	var blend_name = key_to_blendshape.get(shape_name, shape_name)
	var index = blendshape_map.get(blend_name, -1)
	if index != -1:
		guitar_mesh.set_blend_shape_value(index, 0.0)

func _on_BGM_stop():
	pre_performing = false

var opponent_alive = true
func _process(_delta: float) -> void:
	if Globals.points >= 5000 and opponent_alive:
		opponent_alive = false
		get_node("/root/Main").kill_opponent_and_reset()
