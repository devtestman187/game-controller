## A settings file that lives in memory: no test reads or writes a player's saved choice.
extends "res://scripts/graphics_file.gd"

var text := ""
var reads := 0


func _init(content: String = "") -> void:
	super("")
	text = content


func read() -> String:
	reads += 1
	return text


func write(new_text: String) -> void:
	text = new_text
