extends Node3D

func _on_beat(_beat_count: int):
	# (FL Beat Marker * 4) - 4 cause I think FL starts at 1 and Godot at 0
	if _beat_count == 8 * 4:
		_activate_light(Globals.LIGHTS.PURPLE)
	if _beat_count == 128:
		_activate_light(Globals.LIGHTS.RED)
	if _beat_count == 192:
		_activate_light(Globals.LIGHTS.PURPLE)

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

func _process(_delta: float) -> void:
	if lights.size() == 0:
		return

func _activate_light(LIGHT: int) -> void:
	for i in range(lights.size()):
		lights[i].visible = (i == LIGHT)
	Globals.currentLight = LIGHT
