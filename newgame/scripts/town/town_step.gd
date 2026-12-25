## One small piece of building the town: it can be called on its own, in any order, and again.
extends RefCounted

var kind: String
var run: Callable


func _init(step_kind: String, step_run: Callable) -> void:
	kind = step_kind
	run = step_run
