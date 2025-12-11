extends Node
class_name SongManager

var song_library: Array[SongData] = []

var current_song: SongData = null

const SONGS_FOLDER := "res://Data/SongData"

func _ready():
	load_song_library()
	print("Loaded songs:", song_library)
	
func load_song_library():
	song_library.clear()
	var dir := DirAccess.open(SONGS_FOLDER)
	if not dir:
		push_error("SongManager: Could not open folder: %s" % SONGS_FOLDER)
		return
	
	dir.list_dir_begin()
	var file_name = dir.get_next()
	
	while file_name != "":
		if !dir.current_is_dir() and file_name.ends_with(".tres"):
			var file_path = SONGS_FOLDER + "/" + file_name
			var resource = load(file_path)
			
			if resource is SongData:
				song_library.append(resource)
			else:
				print("Skipping non-SongData resource:", file_name)
		file_name = dir.get_next()
		
	dir.list_dir_end()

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
