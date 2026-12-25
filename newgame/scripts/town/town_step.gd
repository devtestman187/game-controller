## One small piece of building the town: it can be called on its own, in any order, and again.
extends RefCounted

var kind: String
var run: Callable
## Called if the queue throws the step out before it has run; not set for a step that nothing waits on.
var dropped: Callable
## Whether it changes what is seen, and does not only get something ready.
var shows := false


func _init(step_kind: String, step_run: Callable, step_shows := false) -> void:
	kind = step_kind
	run = step_run
	shows = step_shows
