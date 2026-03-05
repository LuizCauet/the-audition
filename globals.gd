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
