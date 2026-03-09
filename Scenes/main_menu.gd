extends Control

@onready var base_size = Vector2(1920, 1080)
@onready var doorAnimationPlayer = $"../GreenRoom/GreenRoomDoor/AnimationPlayer"
@onready var eyelid = $EyelidOverlay/ColorRect
@onready var start_button = $"CanvasLayer/Start Button"
@onready var main_title = $"CanvasLayer/Main Title"
@onready var Main = $/root/Main

var menu_tween: Tween

func _ready():
	Main.connect("RANDOMIZE_TIMER", self._on_eyes_opened) # calls randomize time again and starts timer
	_scale_ui()
	eyelid.eyes_opened.connect(_on_eyes_opened)
	eyelid.idle_started.connect(_on_idle_started)
	
	# Start with menu hidden
	start_button.modulate.a = 0.0
	main_title.modulate.a = 0.0

	# After 1.5 seconds, start initial wake-up sequence
	await get_tree().create_timer(1.5).timeout
	eyelid.initial_wake_up()

func _on_idle_started():
	menu_tween = create_tween().set_parallel(true)
	menu_tween.tween_property(start_button, "modulate:a", 1.0, 3.0)
	menu_tween.tween_property(main_title, "modulate:a", 1.0, 3.0)

func _scale_ui():
	var viewport_size = get_viewport_rect().size
	var scale_factor = viewport_size / base_size
	scale = Vector2(min(scale_factor.x, scale_factor.y), min(scale_factor.x, scale_factor.y))

func _on_start_pressed() -> void:
	# Kill menu fade if still running
	if menu_tween and menu_tween.is_valid():
		menu_tween.kill()
	
	start_button.disabled = true
	
	# Hide menu immediately
	start_button.hide()
	main_title.hide()
	
	# Trigger wake up animation
	eyelid.wake_up()
	flicker_and_turn_on_light($"../GreenRoom/Name Entering Device/KeyboardLight")
	
	var tween := create_tween()
	var fade_time : int = 3
	var target_volume : int = -7
	var bgms = BGMManager.bgms
	for bgm_player in bgms:
		if bgm_player.playing:
			tween.tween_property(bgm_player, "volume_db", target_volume, fade_time)

func _on_eyes_opened():
	hide()
	$GreenRoomDoorTimer.wait_time = _randomizeWaitTime()

func flicker_and_turn_on_light(light : Light3D):
	var starting_energy = light.light_energy
	light.light_energy = 0.2
	light.visible = true
	await get_tree().create_timer(0.1).timeout
	light.visible = false
	await get_tree().create_timer(0.5).timeout
	light.visible = true
	light.light_energy = starting_energy
	await get_tree().create_timer(0.25).timeout
	light.visible = false
	await get_tree().create_timer(0.1).timeout
	light.visible = true

func _randomizeWaitTime() -> float:
	var random = randf()
	var wait_time : float
	
	#return 1
	
	if Globals.run_count <= 2:
		if random < 0.1:
			wait_time = randf_range(10, 20)
		elif random < 0.8:
			wait_time = randf_range(15, 25)
		else:
			wait_time = randf_range(25, 40)
	else:
		if random < 0.1:
			wait_time = randf_range(3, 10)
		elif random < 0.8:
			wait_time = randf_range(10, 25)
		else:
			wait_time = randf_range(15, 25)
	
	return wait_time
