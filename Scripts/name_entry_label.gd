extends Label3D

@export var number : int
@export var date : String = ""
@export var contestant_name : String = ""
@export var label_number : int

func update_text(_number : int, _date : String, _name : String):
	date = _date
	contestant_name = _name
	
	if _number == 0: # The First
		text = ""
	else:
		number = _number - label_number
		text = "%05d   %s   %s" % [number, date, contestant_name]
	
