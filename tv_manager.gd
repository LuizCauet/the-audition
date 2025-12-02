extends Node

@onready var viewport := $TVViewport
@onready var cameras := viewport.get_children().filter(func(n): return n is Camera3D)

var current_idx := 0

func _ready():
	switch_camera(0)

func switch_camera(idx):
	current_idx = idx % cameras.size()
	for cam in cameras:
		cam.current = false
	cameras[current_idx].current = true

func next_camera():
	switch_camera(current_idx + 1)

func prev_camera():
	switch_camera(current_idx - 1)
