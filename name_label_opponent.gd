extends Label3D

func _on_contestant_number_and_date_contestant_number_signal(opponent_number : int) -> void:
	text = "$0x" + str(opponent_number)
