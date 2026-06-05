extends Light3D

@export_group("Light Flicker Settings")
@export var min_intensity := 0.2        # lowest energy during flicker
@export var max_intensity := 3.0        # normal brightness
@export var flicker_chance := 0.25      # chance to flicker each cycle
@export var min_flicker_time := 0.03    # shortest flicker blink
@export var max_flicker_time := 0.12    # longest flicker blink
@export var base_interval := 0.2        # how often to *try* flickering
@export_group("Light Color")
@export var default_color : Color = Color("b2d9b9")
@export var future_color : Color = Color("000000")

var _base_energy := 0.0
@onready var Main = get_node("/root/Main")

func _ready():
	_base_energy = light_energy
	flicker_loop()


func flicker_loop() -> void:
	# infinite loop with random flicker behavior
	while true:
		await get_tree().create_timer(base_interval).timeout
		
		if randf() < flicker_chance:
			# Do 1–3 flickers
			var blinks = randi_range(1, 3)
			for i in blinks:
				# Light off / dim
				light_energy = randf_range(min_intensity, min_intensity + 0.1)
				await get_tree().create_timer(randf_range(min_flicker_time, max_flicker_time)).timeout
				
				# Light on / bright
				light_energy = randf_range(_base_energy * 0.9, max_intensity)
				await get_tree().create_timer(randf_range(min_flicker_time, max_flicker_time)).timeout

		# After flickering, restore normal light
		light_energy = _base_energy


func _on_main_chosen_variant_signal(variant: VariantResource) -> void:
	light_color = default_color
	var variant_id = variant.id
	match variant_id:
		"Future":
			light_color = future_color
	
