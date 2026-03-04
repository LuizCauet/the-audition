extends Resource
class_name VariantResource

@export var id : String
@export var props_and_lighting_scene : PackedScene

@export_group("Flags")
@export var flags : Dictionary = {
	"HIDE_TV" : false,
	"HIDE_NPC" : false,
	"HIDE_GUITAR" : false,
} # To control per venue gameplay behaviors

@export_group("Meta")
@export var weight : int = 1

# Maybe use in future
@export var color_tint : Color = Color.WHITE
