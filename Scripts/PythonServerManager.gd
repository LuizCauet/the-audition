# ServerManager.gd
extends Node

var server_started := false

func _ready():
	start_server()

func start_server():
	var script_path = ProjectSettings.globalize_path("res://Hendrix Engine/Genetic Algorithm/api.py")

	var pid = OS.create_process(
		"python3",
		[script_path]
	)

	if pid != -1:
		server_started = true
		print("Server started with PID:", pid)
	else:
		push_error("Failed to start Python server")
