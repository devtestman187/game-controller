## The race's saved choices in memory: no test reads or writes a player's file.
extends "res://scripts/race/race_file.gd"

var text := ""
var reads := 0


func _init(content: String = "") -> void:
	super()
	text = content


func read() -> String:
	reads += 1
	return text


func write(new_text: String) -> void:
	text = new_text
