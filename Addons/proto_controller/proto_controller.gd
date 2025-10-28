# ProtoController v1.0 by Brackeys
# CC0 License
# Intended for rapid prototyping of first-person games.
# Happy prototyping!

extends CharacterBody3D

## Can we move around?
@export var can_move : bool = true
## Are we affected by gravity?
@export var has_gravity : bool = true
## Can we press to jump?
@export var can_jump : bool = true
## Can we hold to run?
@export var can_sprint : bool = false
## Can we press to enter freefly mode (noclip)?
@export var can_freefly : bool = false

@export_group("Speeds")
## Look around rotation speed.
@export var look_speed : float = 0.002
## Normal speed.
@export var base_speed : float = 7.0
## Speed of jump.
@export var jump_velocity : float = 4.5
## How fast do we run?
@export var sprint_speed : float = 10.0
## How fast do we freefly?
@export var freefly_speed : float = 25.0

@export_group("Input Actions")
## Name of Input Action to move Left.
@export var input_left : String = "ui_left"
## Name of Input Action to move Right.
@export var input_right : String = "ui_right"
## Name of Input Action to move Forward.
@export var input_forward : String = "ui_up"
## Name of Input Action to move Backward.
@export var input_back : String = "ui_down"
## Name of Input Action to Jump.
@export var input_jump : String = "ui_accept"
## Name of Input Action to Sprint.
@export var input_sprint : String = "sprint"
## Name of Input Action to toggle freefly mode.
@export var input_freefly : String = "freefly"

var mouse_captured : bool = false
var look_rotation : Vector2
var move_speed : float = 0.0
var freeflying : bool = false

## IMPORTANT REFERENCES
@onready var head: Node3D = $Head
@onready var collider: CollisionShape3D = $Collider

# Points Tracking For Testing
@onready var ScoreLabel: Label3D = get_node("/root/Main/ScoreLabel")
var points = 0

# Key Playing Handling Setup
var key_playing := {}
var key_bindings_D_MINOR := []

# Move Validation, Start at Q
var current_string = 3
var current_fret = 1
# Define the layout as arrays per string
var strings := {
	3: [KEY_Q, KEY_W, KEY_E, KEY_R],
	2: [KEY_A, KEY_S, KEY_D, KEY_F],
	1: [KEY_Z, KEY_X, KEY_C, KEY_V],
}

# Returns Dictionary with keys "string":int and "fret":int
func get_string_and_fret(key_code: int) -> Dictionary:
	for string_num in strings.keys():
		var index = strings[string_num].find(key_code)
		if index != -1:
			return {"string": string_num, "fret": index + 1}
	return {"string": -1, "fret": -1}


func _ready() -> void:
	check_input_mappings()
	look_rotation.y = rotation.y
	look_rotation.x = head.rotation.x
	
	key_bindings_D_MINOR = [
	{"key": KEY_Q, "player": $D4} ,
	{"key": KEY_W, "player": $"Fail Sounds/Fail1"},
	{"key": KEY_E, "player": $"Fail Sounds/Fail1"},
	{"key": KEY_R, "player": $A4} ,
	
	{"key": KEY_A, "player": $'A#4'} ,
	{"key": KEY_S, "player": $D5} ,
	{"key": KEY_D, "player": $F5} ,
	{"key": KEY_F, "player": $G5} ,
	
	{"key": KEY_Z, "player": $A5} ,
	{"key": KEY_X, "player": $'A#5'} ,
	{"key": KEY_C, "player": $C6} ,
	{"key": KEY_V, "player": $D6} ,
	
	]
	
func _unhandled_input(event: InputEvent) -> void:
	# Mouse capturing
	#if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
	#	capture_mouse()
	#if Input.is_key_pressed(KEY_ESCAPE):
	#	#release_mouse()
	
	# Look around
	if mouse_captured and event is InputEventMouseMotion:
		rotate_look(event.relative)
	
	# Toggle freefly mode
	if can_freefly and Input.is_action_just_pressed(input_freefly):
		if not freeflying:
			enable_freefly()
		else:
			disable_freefly()
	
func isValidMove(key_code, currentFret: int) -> bool:
	var target_string = get_string_and_fret(key_code)["string"] # 3, 2, or 1
	var target_fret = get_string_and_fret(key_code)["fret"] # 1, 2, 3, or 4
	
	# Debug
	#print("\nValidating Move:")
	#print("target_string ", target_string)
	#print("target_fret ", target_fret)
	
	if target_fret == currentFret and target_string == current_string:
		# print("Valid Move: Same Key")
		return true
	elif abs(target_fret - currentFret) == target_string:
		# print("Valid Move: ", target_fret, "- ", currentFret, "== ", target_fret - currentFret)
		return true
	else:
		# print("Invalid Move ", target_fret, "- ", currentFret, "== ", target_fret - currentFret)
		return false
	

var D_MINOR = 1
var currentScale = D_MINOR
var wasPunished = false	

var previousKeyCode;
var previousString;
var currentString;
var points_to_gain = 100

func handle_key_input(binding: Dictionary):
	var key_code = binding["key"]
	var player: AudioStreamPlayer = binding["player"]
	
	if Input.is_key_pressed(key_code):
		if not key_playing.get(key_code, false):
			if isValidMove(key_code, current_fret):
				currentString = get_string_and_fret(key_code)["string"]
				
				# Diminishing returns on repetition
				if previousString == currentString or previousKeyCode == key_code:
					points_to_gain -= 10
				else: # currentString !+ prevString or prevKey != key_code
					points_to_gain = 100				
				
				print(previousString)
				print(currentString)
				print(points_to_gain)
				print()
				
				previousString = currentString
				previousKeyCode = key_code
					
				player.play()
				key_playing[key_code] = true
				points += points_to_gain
				
				var key_info = get_string_and_fret(key_code)
				current_fret = key_info["fret"]
				current_string = key_info["string"]
			else: # Invalid Move
				# Reduce Points
				var randomNumber = randi_range(1, 4)
				var path = "Fail Sounds/Fail%d" % randomNumber
				var FailPlayer: AudioStreamPlayer = get_node(path)
				FailPlayer.play() # Play shitty sound
				points -= 10 # -10 points per frame held down
				
	else:
		if key_playing.get(key_code, false):
			player.stop()
			key_playing[key_code] = false

func _physics_process(delta: float) -> void:
	
	ScoreLabel.text = "Score: %d" % [points]
	if points > 0:
		pass # Change to Green
	if points < 0:
		pass #change to red
		
	if Globals.playingEnabled:
		if currentScale == D_MINOR:
			for binding in key_bindings_D_MINOR:
				handle_key_input(binding)
	
	# Apply gravity to velocity
	if has_gravity:
		if not is_on_floor():
			velocity += get_gravity() * delta

	# Apply jumping
	if can_jump:
		if Input.is_action_just_pressed(input_jump) and is_on_floor():
			velocity.y = jump_velocity

	# Modify speed based on sprinting
	if can_sprint and Input.is_action_pressed(input_sprint):
			move_speed = sprint_speed
	else:
		move_speed = base_speed

	# Apply desired movement to velocity
	if can_move:
		var input_dir := Input.get_vector(input_left, input_right, input_forward, input_back)
		var move_dir := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		if move_dir:
			velocity.x = move_dir.x * move_speed
			velocity.z = move_dir.z * move_speed
		else:
			velocity.x = move_toward(velocity.x, 0, move_speed)
			velocity.z = move_toward(velocity.z, 0, move_speed)
	else:
		velocity.x = 0
		velocity.y = 0
	
	# Use velocity to actually move
	move_and_slide()


## Rotate us to look around.
## Base of controller rotates around y (left/right). Head rotates around x (up/down).
## Modifies look_rotation based on rot_input, then resets basis and rotates by look_rotation.
func rotate_look(rot_input : Vector2):
	look_rotation.x -= rot_input.y * look_speed
	look_rotation.x = clamp(look_rotation.x, deg_to_rad(-85), deg_to_rad(85))
	look_rotation.y -= rot_input.x * look_speed
	rotation.y = look_rotation.y
	head.rotation.x = look_rotation.x



func enable_freefly():
	collider.disabled = true
	freeflying = true
	velocity = Vector3.ZERO

func disable_freefly():
	collider.disabled = false
	freeflying = false


func capture_mouse():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	mouse_captured = true


func release_mouse():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	mouse_captured = false


## Checks if some Input Actions haven't been created.
## Disables functionality accordingly.
func check_input_mappings():
	if can_move and not InputMap.has_action(input_left):
		push_error("Movement disabled. No InputAction found for input_left: " + input_left)
		can_move = false
	if can_move and not InputMap.has_action(input_right):
		push_error("Movement disabled. No InputAction found for input_right: " + input_right)
		can_move = false
	if can_move and not InputMap.has_action(input_forward):
		push_error("Movement disabled. No InputAction found for input_forward: " + input_forward)
		can_move = false
	if can_move and not InputMap.has_action(input_back):
		push_error("Movement disabled. No InputAction found for input_back: " + input_back)
		can_move = false
	if can_jump and not InputMap.has_action(input_jump):
		push_error("Jumping disabled. No InputAction found for input_jump: " + input_jump)
		can_jump = false
	if can_sprint and not InputMap.has_action(input_sprint):
		push_error("Sprinting disabled. No InputAction found for input_sprint: " + input_sprint)
		can_sprint = false
	if can_freefly and not InputMap.has_action(input_freefly):
		push_error("Freefly disabled. No InputAction found for input_freefly: " + input_freefly)
		can_freefly = false
