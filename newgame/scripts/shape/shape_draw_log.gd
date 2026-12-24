## How long the frames that first drew Shape Race's first things took, for the log of a phone run: one line each, once
## an app start. A first draw can wait for the graphics card (shape_celebration.gd).
extends RefCounted

const SpeedLog := preload("res://scripts/speed_log.gd")

## What has had its line, for as long as the app runs.
static var said: Dictionary[String, bool] = {}

var _clock: Callable
## For what is drawn in a frame that is not over yet: that frame's number, and the clock when it was marked.
var _frame: Dictionary[String, int] = {}
var _usec: Dictionary[String, int] = {}


## clock gives microseconds, as Time.get_ticks_usec does.
func _init(clock: Callable = Time.get_ticks_usec) -> void:
	_clock = clock


## what is drawn for the first time in the frame now being made.
func mark(what: String) -> void:
	if said.has(what) or _frame.has(what):
		return
	_frame[what] = Engine.get_process_frames()
	_usec[what] = _clock.call()


## Once a frame: what was drawn in a frame that is over gets its line.
func tick() -> void:
	for what: String in _frame.keys():
		if Engine.get_process_frames() <= _frame[what]:
			continue
		var now: int = _clock.call()
		SpeedLog.put("SHAPE-DRAW first=%s ms=%.0f" % [what, (now - _usec[what]) / 1000.0])
		said[what] = true
		_frame.erase(what)
		_usec.erase(what)
