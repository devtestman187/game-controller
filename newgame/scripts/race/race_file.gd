## The file that keeps the race's slider choices on this device. race_sliders.gd reads what is in it; tests put a
## fake in its place.
extends "res://scripts/text_file.gd"


func _init(file_path: String = "user://race.json") -> void:
	super(file_path)
