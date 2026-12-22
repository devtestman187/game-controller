## The last host, kept in memory: no test writes the device's own file.
extends "res://scripts/join/last_host_file.gd"

var kept := ""


func read() -> String:
	return kept


func write(address: String) -> void:
	kept = address
