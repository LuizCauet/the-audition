extends Node

signal beat(beat_count)

var BPM: float = 120
var beat_interval
var timer = 0
var beat_count = 0
var subdivision: int = 1 # 1 = quarter notes, 2 = eighths, 4 = sixteenths
var active = false

func _ready():
	recalculate_interval()
	
func _process(delta):
	if not active:
		return
	
	timer += delta
	while timer >= beat_interval:
		timer -= beat_interval
		beat_count += 1
		emit_signal("beat", beat_count)

func recalculate_interval():
	beat_interval = (60 / BPM) / subdivision

func set_bpm(new_bpm: float):
	BPM = new_bpm
	recalculate_interval()

func start():
	active = true
	timer = 0.0
	beat_count = 0

func stop():
	active = false

func reset():
	print("beat manager reset")
	stop()
	timer = 0.0
	beat_count = 0
	
