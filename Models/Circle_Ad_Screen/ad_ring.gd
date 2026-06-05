extends MeshInstance3D

@export var ads_folder := "res://Models/Circle_Ad_Screen/Ads"
@export var change_interval := 20

var ads: Array[Texture2D] = []
var current_ad := 0
var material: StandardMaterial3D

func _ready():
	# Get and duplicate the material
	var original_material = get_surface_override_material(0)

	if original_material == null:
		push_error("No Surface Override Material assigned!")
		return

	material = original_material.duplicate()
	set_surface_override_material(0, material)

	load_ads()

	if ads.is_empty():
		push_error("No ads found in " + ads_folder)
		return

	set_ad(0)

	var timer := Timer.new()
	timer.wait_time = change_interval
	timer.autostart = true
	timer.timeout.connect(next_ad)
	add_child(timer)

func load_ads():
	var dir = DirAccess.open(ads_folder)

	if dir == null:
		push_error("Could not open folder: " + ads_folder)
		return

	dir.list_dir_begin()

	while true:
		var file = dir.get_next()

		if file == "":
			break

		if dir.current_is_dir():
			continue

		var extension = file.get_extension().to_lower()

		if extension in ["png", "jpg", "jpeg", "webp"]:
			var texture = load(ads_folder.path_join(file))

			if texture is Texture2D:
				ads.append(texture)

	dir.list_dir_end()

func next_ad():
	current_ad = (current_ad + 1) % ads.size()
	set_ad(current_ad)

func set_ad(index: int):
	material.albedo_texture = ads[index]
	material.emission_texture = ads[index]

	#print("Showing ad:", ads[index].resource_path)
