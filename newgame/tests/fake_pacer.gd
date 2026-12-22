## A made-up environment in place of the process one, so no test touches the real one. Keeps every write.
extends "res://scripts/pacer.gd"

var values: Dictionary[String, String] = {}
## The values written under the wish's name, in order.
var asked: Array[String] = []


func _init(applied_rate: String = "") -> void:
	if applied_rate != "":
		values["THUMB_GAME_RATE_APPLIED"] = applied_rate


func _read(name: String) -> String:
	return values.get(name, "")


func _write(name: String, value: String) -> void:
	values[name] = value
	if name == "THUMB_GAME_RATE_WISH":
		asked.append(value)
