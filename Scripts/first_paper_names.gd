extends Node3D

var chosenVariant : VariantResource

var date : String = ""
var contestant_number : int = 0
var name_labels : Array[Label3D] = []

func _on_date_and_number_signal(selected_date : String, number : int) -> void:
	date = selected_date
	contestant_number = number
	
	while chosenVariant == null:
		await get_tree().create_timer(0.1).timeout
	
	for label in name_labels:
		
		if chosenVariant.id == "TheFirst":
			label.update_text(0, "", "")
		else:
			var chosen_name : String = Globals.available_names.pop_at(randi_range(0, len(Globals.available_names) - 1))
			Globals.chosen_names.append(chosen_name)
			
			var length = len(chosen_name)
			if length != 6:
				for i in range(6 - length):
					chosen_name += " "
			
			label.update_text(contestant_number, date, chosen_name)
		
		Globals.check_if_available_names_should_reset()
	
func _ready():
	for child in get_children():
		name_labels.append(child)


func _on_main_chosen_variant_signal(chosen : VariantResource) -> void:
	print("Paper names received variant signal: " + chosen.id)
	chosenVariant = chosen


func _on_contestant_number_and_date_date_and_number_signal(String: Variant, int: Variant) -> void:
	pass # Replace with function body.
