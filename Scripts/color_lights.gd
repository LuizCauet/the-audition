extends Node3D

@onready var song_manager : SongManager = get_node("/root/Main/Audio/SongManager")

var currentKeyChangeIndex : int = 0

func decode_light_from_key(starting_key : KeyChangeData.starting_keys):
	match starting_key:
		KeyChangeData.starting_keys.Q:
			return Globals.LIGHTS.PURPLE
		KeyChangeData.starting_keys.W:
			return Globals.LIGHTS.RED
		KeyChangeData.starting_keys.E:
			return Globals.LIGHTS.BLUE
		KeyChangeData.starting_keys.R:
			return Globals.LIGHTS.YELLOW
	return null

func _on_beat(_beat_count: int):
	var song = song_manager.get_current_song()
	if song == null:
		return
	
	var key_changes = song.key_changes
	
	if currentKeyChangeIndex >= key_changes.size():
		return
	
	var next_change : KeyChangeData = key_changes[currentKeyChangeIndex]
	
	if _beat_count == next_change.beat:
		var light = decode_light_from_key(next_change.starting_key) # CHANGE TO DECODE LIGHT FROM KEY
		_activate_light(light)
		currentKeyChangeIndex += 1

var lights: Array[Light3D] = []
var current_index: int = 0

func _ready() -> void:
	# Connect to BeatManager
	BeatManager.connect("beat", self._on_beat)
	TurnHandler.connect("turn_switch_warning", self._on_turn_switch_warning)
	
	# Find all Spotlight nodes inside the 4 child nodes
	for child in get_children():
		var spotlight := child.get_node_or_null("Spotlight")
		if spotlight and spotlight is SpotLight3D:
			lights.append(spotlight)

func _activate_light(LIGHT: int) -> void:
	for i in range(lights.size()):
		lights[i].visible = (i == LIGHT)
	Globals.currentLight = LIGHT

func _on_turn_switch_warning():
	blink_current_light(3)

func blink_current_light(times: int = 3) -> void:
	var interval : float = 60.0 / BeatManager.BPM
	if Globals.currentLight == null:
		return

	var spotlight = lights[Globals.currentLight]
	if spotlight == null:
		return

	for i in range(times * 2): # off/on counts
		spotlight.visible = i % 2 == 1
		await get_tree().create_timer(interval).timeout
