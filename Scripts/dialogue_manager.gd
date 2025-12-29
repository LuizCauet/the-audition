extends Node

@onready var dialogue_text : Label = $"../../Player/Head/Camera3D/Dialogue/Text"
@onready var backdrop : ColorRect = $"../../Player/Head/Camera3D/Dialogue/Backdrop"

func TickText():	
	while dialogue_text.visible_characters < dialogue_text.text.length():
		dialogue_text.visible_characters += 1
		await get_tree().create_timer(0.03).timeout

func ShowText_ForDuration(text : String, showDuration : float):
	dialogue_text.visible_characters = 0
	dialogue_text.text = text
	dialogue_text.visible = true
	backdrop.visible = true
	TickText()
	await get_tree().create_timer(showDuration, false).timeout
	dialogue_text.visible = false
	backdrop.visible = false
	
func hide_dialogue():
	dialogue_text.visible = false
	backdrop.visible = false
