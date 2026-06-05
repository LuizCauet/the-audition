extends Node

@export var default_colors = [Color.RED, Color.BLACK, Color.BLACK]
@export var future_colors = [Color.DODGER_BLUE, Color.BLACK, Color.BLACK]
var current_colors = default_colors

@onready var Main = $"../.."

func _ready() -> void:
	Main.connect("chosen_variant_signal", self._on_main_chosen_variant_signal)

signal flash_colors(current_colors : Array)

func _on_main_chosen_variant_signal(chosen : VariantResource):
	var id = chosen.id
	
	match id:
		"Future":
			current_colors = future_colors
	
	emit_signal("flash_colors", current_colors)
