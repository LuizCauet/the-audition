extends Node

@onready var player = $"../../Player"
@onready var player_anim = $"../../Player/AnimationPlayer"
@onready var dialogueManager = $"../Dialogue Manager"
@onready var SSM = $"../../GreenRoom/SSM"
var started = false

var showDuration : float = 2.0
# EVENT SEQUENCER FOR THE TUTORIAL SEGMENT
func start():
	if started:
		return
	started = true
	player.stop_all_players()
	Globals.IN_TUTORIAL = true
	Globals.playingEnabled = false
	player_anim.play("Turn_To_NPC")
	dialogueManager.ShowText_ForDuration("YOU SEEM TO BE STRUGGLING.", showDuration)
	await get_tree().create_timer(showDuration).timeout
	dialogueManager.ShowText_ForDuration("IF YOU CONTINUE PLAYING LIKE THAT,\nIT WILL ONLY GET YOU KILLED.", showDuration * 2)
	await get_tree().create_timer(showDuration * 2).timeout
	SSM.visible = true
	dialogueManager.ShowText_ForDuration("LET ME GIVE YOU A HAND.", showDuration)
	await get_tree().create_timer(showDuration).timeout
	player_anim.play("turn_away_from_npc")
	Globals.playingEnabled = true


func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == "turn_away_from_npc":
		Globals.IN_TUTORIAL = false
