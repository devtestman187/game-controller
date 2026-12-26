## One thing that must have been drawn once before the game plays it: its name, and what makes a small node that
## draws it (null when it cannot).
extends RefCounted

var name: String
var make: Callable


func _init(entry_name: String, maker: Callable) -> void:
	name = entry_name
	make = maker
