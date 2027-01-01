## The file that keeps the last speed results on this device. speed_results.gd reads what is in it.
extends "res://scripts/text_file.gd"


func _init(file_path: String = "user://speed_results.json") -> void:
	super(file_path)
