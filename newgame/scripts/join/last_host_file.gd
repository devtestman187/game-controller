## The file on this device that keeps the address of the host that worked last.
extends "res://scripts/text_file.gd"

const Words := preload("res://scripts/join/finder_words.gd")


func _init(file_path: String = "user://last-host.txt") -> void:
	super(file_path)


## Empty when there is none, or when the file holds anything but a private address.
func read() -> String:
	var text := super().strip_edges()
	return text if Words.is_private(text) else ""
