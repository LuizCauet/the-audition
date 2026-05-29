extends Label3D

# Updates label with generated CONTESTANT NUMBER and DATE based on chosen variant
signal contestant_number_signal(int)
signal date_and_number_signal(String, int)

var variant_id : String
var variant_info := {
	"Base" : {"CN_MIN" : 9000, "CN_MAX" : 10000, "YEAR" : 2012},
	"Near-Future" : {"CN_MIN" : 10001, "CN_MAX" : 10500, "YEAR" : 2013},
	"TheFirst" : {"CN_MIN" : 1, "CN_MAX" : 1, "YEAR" : 2007},
	"Future" : {"CN_MIN" : 55000, "CN_MAX" : 57000, "YEAR" : 2035},
}

var contestant_number : int = 0
var date : String = ""
var joined_info = ""


func _on_main_chosen_variant_signal(chosen_variant : VariantResource) -> void:
	var info = variant_info[chosen_variant.id]
	var CN_MIN = info["CN_MIN"]
	var CN_MAX = info["CN_MAX"]
	var YEAR = info["YEAR"]
	
	contestant_number = randi_range(CN_MIN, CN_MAX)
	
	var month : int
	var day : int
	
	match chosen_variant.id:
		"TheFirst":
			# Fixed canonical date
			month = 7
			day = 7
			contestant_number_signal.emit(contestant_number + 1)
		
		"Near-Future":
			# Only first 3 months of 2013
			month = randi_range(1, 3)
			day = _get_random_day_for_month(month, YEAR)
			contestant_number_signal.emit(contestant_number - 1)
		
		_:
			# Base and any future variants
			month = randi_range(1, 12)
			day = _get_random_day_for_month(month, YEAR)
			contestant_number_signal.emit(contestant_number - 1)
	
	date = "%02d-%02d-%04d" % [day, month, YEAR]
	text = "%05d %s" % [contestant_number, date] #str(contestant_number) + " " + date
	
	
	# Update name Labels
	date_and_number_signal.emit(date, contestant_number)

func _get_random_day_for_month(month: int, year: int) -> int:
	var days_in_month : int
	
	match month:
		1, 3, 5, 7, 8, 10, 12:
			days_in_month = 31
		4, 6, 9, 11:
			days_in_month = 30
		2:
			if (year % 4 == 0 and year % 100 != 0) or (year % 400 == 0):
				days_in_month = 29
			else:
				days_in_month = 28
	
	return randi_range(1, days_in_month)
