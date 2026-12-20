extends Node

@onready var viewport := $TVViewport
@onready var cameras := viewport.get_children().filter(func(n): return n is Camera3D)

var current_idx := 0

var automatic_switching : bool = true

func _ready():
	var camera_index : int = 0
	switch_camera(camera_index)
	while automatic_switching:
		await get_tree().create_timer(2.5).timeout
		camera_index -= 1
		switch_camera(camera_index)

func switch_camera(idx):
	current_idx = idx % cameras.size()
	for cam in cameras:
		cam.current = false
	cameras[current_idx].current = true

func next_camera():
	automatic_switching = false
	switch_camera(current_idx + 1)

func prev_camera():
	automatic_switching = false
	switch_camera(current_idx - 1)
