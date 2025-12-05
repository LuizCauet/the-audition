extends CSGBox3D

var speed = 10
var colorsRed = [Color.RED, Color.BLACK, Color.BLACK]
var colorsGreen = [Color.GREEN, Color.BLACK, Color.BLACK]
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

func _process(delta):
	if mat == null:
		return
	
	var colors = []
	if Globals.points > 0:
		colors = colorsGreen
	else:
		colors = colorsRed
	
	t += delta * speed
	var segment = int(t) % colors.size()
	var local_t = fmod(t, 1.0)
	var c1 = colors[segment]
	var c2 = colors[(segment + 1) % colors.size()]
	mat.emission = c1.lerp(c2, local_t)
