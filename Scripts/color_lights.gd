extends Node3D

@export var switch_interval: float = 1.5  # seconds between switches
var timer: float = 0.0
var lights: Array[Light3D] = []
var current_index: int = 0

func _ready() -> void:
	# Find all Spotlight nodes inside the 4 child nodes
	for child in get_children():
		var spotlight := child.get_node_or_null("Spotlight")
		if spotlight and spotlight is SpotLight3D:
			lights.append(spotlight)
				
	if lights.size() > 0:
		_activate_light(0)

func _process(delta: float) -> void:
	if lights.size() == 0:
		return

	timer += delta
	if timer >= switch_interval:
		timer = 0.0
		current_index = (current_index + 1) % lights.size()
		_activate_light(current_index)

func _activate_light(index: int) -> void:
	for i in range(lights.size()):
		lights[i].visible = (i == index)
