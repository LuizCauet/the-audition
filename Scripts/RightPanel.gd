extends CSGBox3D

@onready var label: Label3D = $Label3D

@export var words: Array[String] = ["MAKE", "", "MAKE", "", 
									"SOME", "", "SOME", "", 
									"NOISE", "", "NOISE", ""]
@export var switch_interval: float = 0.1  # seconds per word

var current_index: int = 0
var timer: float = 0.0

var speed = 10
var colors = [Color.RED, Color.BLACK, Color.BLACK]
var t = 0.0
var mat: StandardMaterial3D

func _ready():
	mat = material_override
	if mat == null:
		mat = get_material()
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.emission_enabled = true
		material_override = mat
	
	if words.size() > 0:
		label.text = words[0]

func _process(delta):
	if mat == null:
		return

	t += delta * speed
	var segment = int(t) % colors.size()
	var local_t = fmod(t, 1.0)
	var c1 = colors[segment]
	var c2 = colors[(segment + 1) % colors.size()]
	mat.emission = c1.lerp(c2, local_t)
	
	if words.size() == 0:
		return
	
	timer += delta
	if timer >= switch_interval:
		timer = 0.0
		current_index = (current_index + 1) % words.size()
		label.text = words[current_index]
