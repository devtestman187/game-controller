## One small piece of building the town: it can be called on its own, in any order, and again.
extends RefCounted

var kind: String
var run: Callable
## Called if the queue throws the step out before it has run; not set for a step that nothing waits on.
var dropped: Callable
## Whether it changes what is seen, and does not only get something ready.
var shows := false
## Set for a step that needs what another thread is still making: whoever runs one step a picture asks can_run() first
## and waits, where running it would stop the picture. Not set: it runs at any time.
var waits_for: Callable


func _init(step_kind: String, step_run: Callable, step_shows := false) -> void:
	kind = step_kind
	run = step_run
	shows = step_shows


func can_run() -> bool:
	return not waits_for.is_valid() or waits_for.call()
