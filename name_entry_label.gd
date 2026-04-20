extends Label3D

@export var number : String
@export var date : String = ""
@export var contestant_name : String = ""
@export var label_number : int

func update_text(_number : int, _date : String, _name : String):
	if _number == 0: # The First
		number = ""
	else:
		number = str(_number - label_number)
	
	date = _date
	contestant_name = _name
	
	text = "%s   %s   %s" % [number, date, contestant_name]
	
