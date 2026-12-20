# BGMManager.gd
extends Node

# Index of next BGM to play
var bgm_index := 0
# Array to store your BGM AudioStreamPlayer nodes
var bgms := []

# Register BGMs from the current scene
func register_bgms(bgm_nodes: Array):
	bgms = bgm_nodes

# Play the next BGM in the list
func play_next_bgm():
	if bgms.size() == 0:
		return
	# Stop all BGMs first
	for bgm in bgms:
		bgm.stop()
	# Play the next one
	bgms[bgm_index].play()
	# Move index to the next, loop back if needed
	bgm_index = (bgm_index + 1) % bgms.size()

func stop_all_bgm(fade_time := 5):
	for bgm in bgms:
		if bgm != null and bgm.playing:
			var original_db = -30	# Starting Volume dB
			var tween := create_tween()
			tween.tween_property(bgm, "volume_db", -80.0, fade_time)

			# After fading, stop the audio and restore the volume
			tween.tween_callback(func():
				bgm.stop()
				bgm.volume_db = original_db)

func raise_volume():
	var tween := create_tween()
	var fade_time : int = 3
	var target_volume : int = -7
	for bgm_player in bgms:
		if bgm_player.playing:
			tween.tween_property(bgm_player, "volume_db", target_volume, fade_time)
