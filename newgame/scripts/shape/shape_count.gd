## Shape Race's 3, 2, 1: the race's card in the middle of the whole screen.
extends "res://scripts/race/race_count.gd"


func _init() -> void:
	super()
	label.name = "CountNumber"


func show_number(number: int) -> void:
	show_count(str(number))
