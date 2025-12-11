extends Node3D

@onready var song_manager : SongManager = get_node("/root/Main/Audio/SongManager")

var currentKeyChangeIndex : int = 0

func decode_light_from_scale(key_change_scale : Globals.SCALES):
	match key_change_scale:
		Globals.SCALES.D_MINOR:
			return Globals.LIGHTS.PURPLE
		Globals.SCALES.D_SHARP_PHRYGIAN:
			return Globals.LIGHTS.RED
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
		var light = decode_light_from_scale(next_change.scale)
		_activate_light(light)
		currentKeyChangeIndex += 1

var lights: Array[Light3D] = []
var current_index: int = 0

func _ready() -> void:
	# Connect to BeatManager
	BeatManager.connect("beat", self._on_beat)
	
	# Find all Spotlight nodes inside the 4 child nodes
	for child in get_children():
		var spotlight := child.get_node_or_null("Spotlight")
		if spotlight and spotlight is SpotLight3D:
			lights.append(spotlight)

func _activate_light(LIGHT: int) -> void:
	for i in range(lights.size()):
		lights[i].visible = (i == LIGHT)
	Globals.currentLight = LIGHT
