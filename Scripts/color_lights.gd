extends Node3D



func _on_beat(_beat_count):
	pass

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
				
	if lights.size() > 0:
		_activate_light(0)

func _process(_delta: float) -> void:
	if lights.size() == 0:
		return
	
	_activate_light(0)

func _activate_light(index: int) -> void:
	for i in range(lights.size()):
		lights[i].visible = (i == index)
