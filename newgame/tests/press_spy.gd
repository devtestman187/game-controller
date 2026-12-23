## Counts the mouse presses that no one used.
extends Node

var reached := 0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		reached += 1
