## A results file that lives in memory: no test reads or writes the results kept on this PC.
extends "res://scripts/results_file.gd"

var text := ""


func _init(content: String = "") -> void:
	super()
	text = content


func read() -> String:
	return text


func write(new_text: String) -> void:
	text = new_text
