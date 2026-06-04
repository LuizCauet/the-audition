extends Node

var playingEnabled = false
var IN_TUTORIAL = false

enum SCALES {D_MINOR, D_SHARP_PHRYGIAN}
var currentScale = SCALES.D_MINOR

enum LIGHTS {PURPLE, RED, BLUE, YELLOW}
var currentLight : int

var light_to_starting_key = {
	LIGHTS.PURPLE : "Q",
	LIGHTS.RED : "W",
	LIGHTS.BLUE : "E",
	LIGHTS.YELLOW : "R"
}

var points = 0

var run_count : int = 1
var ga_server_pid: int = -1

var names : Array[String] = ["ALEXIS", "ALEX", "ARCHIE", "ADAN", "AARON", "DUNCAN", "ERI", "LUIZ", "SIYAN", "SEAN", "GIGI", "JESUS", "JESS", "TYANA", "VIVIAN", "WILIAM",
	 "BROC", "ARJUN", "ONELUV", "COPALM", "COREIS", "TRACES", "FIVEW", "DELUX", "EVAN", "GRIEF", "GRIEFP", "HENRY", "DRACO", "LIL L", "LOMINI",
	 "SLIQ", "SAM", "CINRAY", "G ACE", "PROF K", "GABEMT", "ARRDEN", "GHOST", "FRANKI", "KHIRI", "AERO", "KELLAN", "MEDO", "FOLEY", "ANDYW", "LUKAS", "NICKAN",
	 "OLIVER", "CRTROS", "PISTLP", "SHIVA", "SHIVEN", "CORINA", "JOLIS", "JFELD", "NANO", "HHERAK", "JKZILA", "MO"]

var available_names : Array[String] = names
var chosen_names : Array[String] = []

func check_if_available_names_should_reset():
	if len(available_names) <= 7:
		available_names = names
		chosen_names = []
