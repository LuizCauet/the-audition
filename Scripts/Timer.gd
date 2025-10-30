extends CSGBox3D

@onready var label: Label3D = $Label3D
@onready var timer: Timer = $Timer

var showingRandom := true

func _process(_delta):
	if timer.is_stopped() == false:
		if timer.time_left <= 30 and showingRandom:
			showingRandom = false
			
		if showingRandom: 
			label.text = generateRandomTime()
		else:
			label.text = format_time(timer.time_left)
	
func format_time(time_seconds: float) -> String:
	var minutes = 00
	var seconds = int(time_seconds) % 60
	var miliseconds = int((time_seconds - int(time_seconds)) * 100) # 1000 for accuracy, 100For 2 digits
	var nanoseconds = randf_range(1, 99) # int(((time_seconds * 1000) - int(time_seconds * 1000)) * 100) # 1_000_000 for accuracy, 100 For 2 Digits
	
	return "%02d:%02d:%02d:%02d" % [minutes, seconds, miliseconds, nanoseconds]	 

func generateRandomTime() -> String:
	var minutes = randf_range(1, 99)
	var seconds = randf_range(1, 99)
	var miliseconds = randf_range(1, 99)
	var nanoseconds = randf_range(1, 99)
	
	return "%02d:%02d:%02d:%02d" % [minutes, seconds, miliseconds, nanoseconds] 
