extends Node3D

# =============================
# CONFIG
# =============================

const MAX_LENGTH := 6
const BLINK_SPEED := 0.5
const BLEND_PRESS_TIME := 0.1

@onready var Keyboard : MeshInstance3D = $"3D Model/Keyboard"
@onready var name_label : Label3D = $Name
@onready var NamePlateLabel : Label3D = $"../../Stage/Nameplates/Rotator/NamePlate/$PLAYER"

var chosenVariant : VariantResource

# =============================
# STATE
# =============================

var current_name : String = ""
var input_enabled : bool = false

var blink_timer : float = 0.0
var cursor_visible : bool = true

# Cached blendshape indices
var blendshape_indices := {}

# Active pressed keys (index -> remaining time)
var pressed_shapes := {}

# =============================
# QWERTY LOGICAL MAP
# =============================

var KEY_MAP := {
	"Q": "Key 1",
	"W": "Key 2",
	"E": "Key 3",
	"R": "Key 4",
	"T": "Key 5",
	"Y": "Key 6",
	"U": "Key 7",
	"I": "Key 8",
	"O": "Key 9",
	"P": "Key 10",

	"A": "Key 11",
	"S": "Key 12",
	"D": "Key 13",
	"F": "Key 14",
	"G": "Key 15",
	"H": "Key 16",
	"J": "Key 17",
	"K": "Key 18",
	"L": "Key 19",

	"Z": "Key 20",
	"X": "Key 21",
	"C": "Key 22",
	"V": "Key 23",
	"B": "Key 24",
	"N": "Key 25",
	"M": "Key 26",

	"SPACE": "Key 29",
	"BACKSPACE": "Key 27",
	"ENTER": "Key 28"
}

# =============================
# READY
# =============================

func _ready():
	#set_process_input(true)
	cache_blendshapes()
	update_display()
	VenueManager.connect("the_first", on_theFirst_signal)

var in_the_first : bool = false

func on_theFirst_signal():
	in_the_first = true
	
func cache_blendshapes():
	var mesh = Keyboard.mesh
	if mesh == null:
		return
	
	for i in mesh.get_blend_shape_count():
		var shape_name = mesh.get_blend_shape_name(i)
		blendshape_indices[shape_name] = i

# =============================
# PROCESS
# =============================

func _process(delta):
	if input_enabled:
		blink_timer += delta
		if blink_timer >= BLINK_SPEED:
			blink_timer = 0.0
			cursor_visible = !cursor_visible
			update_display()

	# Handle key release timers
	for index in pressed_shapes.keys():
		pressed_shapes[index] -= delta
		if pressed_shapes[index] <= 0:
			Keyboard.set_blend_shape_value(index, 0.0)
			pressed_shapes.erase(index)
			$"Key Release".pitch_scale = randf_range(0.85, 1.2)
			$"Key Release".play()

# =============================
# INPUT
# =============================

func set_input_enabled(value : bool):
	input_enabled = value
	
func _input(event):
	if not input_enabled:
		return
	
	if event is InputEventKey and event.pressed and not event.echo:
		
		# ENTER
		if event.keycode == KEY_ENTER:
			press_key("ENTER")
			if current_name == "":
				return
			if current_name in Globals.chosen_names and chosenVariant.id != "TheFirst":
				flash_text("TAKEN", 0.1)
				return
			$Bell.play()
			complete()
			return
		
		# BACKSPACE
		if event.keycode == KEY_BACKSPACE:
			if current_name.length() > 0:
				current_name = current_name.substr(0, current_name.length() - 1)
				update_display()
			press_key("BACKSPACE")
			return
		
		# SPACE
		if event.keycode == KEY_SPACE:
			if current_name.length() < MAX_LENGTH:
				current_name += " "
				update_display()
			press_key("SPACE")
			return
		
		# Letters
		var character := OS.get_keycode_string(event.keycode).to_upper()
		
		if character.length() == 1 and current_name.length() < MAX_LENGTH:
			if KEY_MAP.has(character):
				current_name += character
				update_display()
				press_key(character)

# =============================
# DISPLAY
# =============================

func update_display():
	var display := current_name
	
	if input_enabled and current_name.length() < MAX_LENGTH:
		if cursor_visible:
			display += "_"
	
	name_label.text = display

var name_label_default_color := "009800" # green

func flash_text(_text : String, interval : float):
	name_label.modulate = "ff0000" # red
	current_name = _text
	update_display()
	await get_tree().create_timer(interval).timeout
	current_name = ""
	update_display()
	await get_tree().create_timer(interval).timeout
	current_name = _text
	update_display()
	await get_tree().create_timer(interval).timeout
	current_name = ""
	update_display()
	current_name = _text
	update_display()
	await get_tree().create_timer(interval).timeout
	current_name = ""
	update_display()
	name_label.modulate = name_label_default_color
	return

# =============================
# KEY PRESS VISUAL
# =============================

func press_key(logical_key : String):
	if not KEY_MAP.has(logical_key):
		return
	
	var shape_name = KEY_MAP[logical_key]
	
	if not blendshape_indices.has(shape_name):
		return
	
	var index = blendshape_indices[shape_name]
	
	Keyboard.set_blend_shape_value(index, 1.0)
	$"Key Press".pitch_scale = randf_range(0.85, 1.2)
	$"Key Press".play()
	pressed_shapes[index] = BLEND_PRESS_TIME

# =============================
# COMPLETE
# =============================

@onready var Main = $"../.."

func complete():
	input_enabled = false
	Main.game_started = true
	Main.player_name = current_name
	update_display()
	Globals.chosen_names.append(current_name.to_upper())
	$AnimationPlayer.play("EJECT")
	NamePlateLabel.text = "$0x" + current_name
	$"../../MainMenu/GreenRoomDoorTimer".start()
	
# =========================
# Signals
# =========================

func _on_color_rect_eyes_opened() -> void:
	if in_the_first:
		return
	print("setting input")
	set_input_enabled(true)


func _on_main_chosen_variant_signal(variant : VariantResource) -> void:
	chosenVariant = variant
