extends Node
class_name SongManager

var song_library: Array[SongData] = [
	preload("res://Data/SongData/Song1Data.tres"),
	preload("res://Data/SongData/Toy.tres"),
]

var current_song: SongData = null

func _ready():
	print("Loaded songs:", song_library)

@onready var audio_player : AudioStreamPlayer3D = $BattleSongsPlayer
@onready var timer : Timer = get_node("/root/Main/Stage/Timer/Timer")

func start_song(song_name : String):
	for song in song_library:
		if song.name == song_name:
			# play song
			current_song = song
			BeatManager.set_bpm(song.bpm)
			audio_player.stream = song.audio_stream
			timer.wait_time = song.length
			audio_player.play()
			timer.start()
			BeatManager.start()

func end_and_resolve():
	audio_player.stop()
	BeatManager.reset()
	
func get_current_song():
	return current_song
