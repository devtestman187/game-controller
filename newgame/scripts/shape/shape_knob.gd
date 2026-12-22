## One value a player may change: its name in shape_tuning.gd, its word, and its ends and step in the plain numbers
## shown. "unit" is how much of the rules' value one shown number is.
extends RefCounted

var key: String
var word: String
var low: float
var high: float
var step: float
var unit: float = 1.0
var suffix: String = ""


func _init(of_key: String, of_word: String, ends: Vector3) -> void:
	key = of_key
	word = of_word
	low = ends.x
	high = ends.y
	step = ends.z
