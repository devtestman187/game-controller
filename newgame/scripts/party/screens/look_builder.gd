## Paints the picking page's heads a little in every picture, so that the page never stops. A head painted before is
## put at once. A new one comes first at its own small size, which is quick, and then as sharp as it is shown.
extends RefCounted

const Want := preload("res://scripts/party/screens/look_want.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const HeadLook := preload("res://scripts/toys/head_picture_look.gd")
const StepQueue := preload("res://scripts/step_queue.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## No new step is started in a picture that has already painted this long, in microseconds. A step takes at most a few
## ms, so a picture stays well inside a 60 Hz frame.
const FRAME_USEC := 6000
## Whose turn comes first: what is on the page at its small size, then the sharp ones, then the sheets not yet opened.
enum Turn { SMALL, SHARP, LATER }

## Heads by turn, no step queue (step_queue.gd): a head asked for later may have to come before one that waits.
var _queues: Array[Array] = [[], [], []]
## What is left of the head being painted.
var _steps := StepQueue.new()
var _current: Want


## Drops everything that waits: the page asks anew for what it shows now.
func clear() -> void:
	for queue in _queues:
		queue.clear()
	if _current != null:
		HeadPicture.abandon(_current.color, _current.look, false, _current.times)
	_current = null
	_steps.clear()


## The head of `look`, `times` its own size, for `put`.
func want(look: PlayerLook, times: int, put: Callable, turn := Turn.SHARP) -> void:
	var drawn := HeadLook.new(look.animal, look.face, look.hat)
	var color := look.ink()
	if HeadPicture.has(color, drawn, false, times):
		put.call(HeadPicture.paint(color, drawn, false, times))
		return
	if turn != Turn.LATER and times > 1:
		_queues[Turn.SMALL].append(Want.new(color, drawn, 1, put))
	_queues[turn].append(Want.new(color, drawn, times, put))


## For the big head, which changes with the tap itself: its small picture is painted here and now, the sharp one first
## of the sharp ones.
func want_at_once(look: PlayerLook, times: int, put: Callable) -> void:
	var drawn := HeadLook.new(look.animal, look.face, look.hat)
	var color := look.ink()
	if HeadPicture.has(color, drawn, false, times):
		put.call(HeadPicture.paint(color, drawn, false, times))
		return
	put.call(HeadPicture.paint(color, drawn))
	_queues[Turn.SHARP].push_front(Want.new(color, drawn, times, put))


func busy() -> bool:
	return _current != null or not (_queues[Turn.SMALL].is_empty() and _queues[Turn.SHARP].is_empty() \
			and _queues[Turn.LATER].is_empty())


## One picture's share of the painting.
func run() -> void:
	var from := Time.get_ticks_usec()
	while busy() and Time.get_ticks_usec() - from < FRAME_USEC:
		_one_step()


func _one_step() -> void:
	if _current == null:
		for queue in _queues:
			if not queue.is_empty():
				_current = queue.pop_front()
				break
		_steps.add_steps(HeadPicture.steps(_current.color, _current.look, false, _current.times))
	_steps.step()
	if _steps.is_empty():
		_current.put.call(HeadPicture.paint(_current.color, _current.look, false, _current.times))
		_current = null
