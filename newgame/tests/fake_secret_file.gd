## The seat's secret, kept in memory only: no test writes the device's own file.
extends "res://scripts/join/secret_file.gd"

var kept := ""


func _load() -> String:
	return kept


func _drop_second() -> void:
	pass


func _store(value: String) -> void:
	kept = value
