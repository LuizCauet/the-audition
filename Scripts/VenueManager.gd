extends Node

var variants: Array[VariantResource] = [
	preload("res://Scenes/Venues/VariantsResources/BaseVenue.tres"),
	preload("res://Scenes/Venues/VariantsResources/Near-Future.tres"),
	preload("res://Scenes/Venues/VariantsResources/TheFirstVenue.tres"),
	preload("res://Scenes/Venues/VariantsResources/Future.tres")
]

signal the_first

func apply_new_variant(PropsContainer: Node3D) -> VariantResource:
	var variant : VariantResource = pick_variant()
	
	var avoidFirstRunCount : int = 1
	
	# Avoid TheFirst and future on first avoidFirstRunCount runs
	if Globals.run_count <= avoidFirstRunCount and (variant.id == "TheFirst" or variant.id == "Near-Future" or variant.id == "Future"):
		while variant.id == "TheFirst" or variant.id == "Near-Future" or variant.id == "Future":
			print("rolling new variant")
			variant = pick_variant()
	
	# Goal here is to load a different variant while signaling that the player is in TheFirst
	if variant.id == "TheFirst":
		# signal
		the_first.emit()
		#load different version
		while variant.id == "TheFirst":
			print("rolling new variant")
			variant = pick_variant()

	
	print("Variant: " + variant.id)
	var instance = variant.props_and_lighting_scene.instantiate()
	PropsContainer.add_child(instance)
	
	return variant
	
# Weighted Random Selection
func pick_variant() -> VariantResource:
	var total_weight : int = 0
	for variant in variants:
		total_weight += max(variant.weight, 0)
	
	if total_weight <= 0:
		push_error("No valid variant weights")
		return null
	
	var roll := randi_range(1, total_weight)
	
	for variant in variants:
		roll -= max(variant.weight, 0)
		if roll <= 0:
			return variant
	
	return variants.back() # Fallback
