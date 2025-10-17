extends CSGBox3D

@onready var label: Label3D = $Label3D

func _process(_delta):
	label.text = format_time($Timer.time_left)

func format_time(time_seconds: float) -> String:
	var minutes = int(time_seconds / 60)
	var seconds = int(time_seconds) % 60
	var miliseconds = int((time_seconds - int(time_seconds)) * 100) # 1000 for accuracy, 100For 2 digits
	var nanoseconds = int(((time_seconds * 1000) - int(time_seconds * 1000)) * 100) # 1_000_000 for accuracy, 100 For 2 Digits
	
	return "%02d:%02d:%02d:%02d" % [minutes, seconds, miliseconds, nanoseconds]	 
