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

func stop_all_bgm():
	for bgm in bgms:
		if bgm != null:
			bgm.stop()
