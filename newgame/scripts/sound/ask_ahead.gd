## What is still to be asked of the loader. Asking costs a fifth of a ms a file on the PC, and a party's sounds are some
## 300 of them: asked in one picture they stop it for 50 ms. So each picture asks only until its time is used up, which
## on a slower device is simply fewer files. No step queue (step_queue.gd): a file waits once however often it is asked
## for, and one picture's time is shared by all that is added in it.
extends RefCounted

## Three of these run at once (effects, engines, hosts), each past its time by at most one file: under 2 ms together.
const PICTURE_US := 200

## Tests make it endless, so that what they listen to does not hang on how busy the computer is.
static var picture_us := PICTURE_US

var _start: Callable
var _queue: Array[String] = []
var _queued: Dictionary[String, bool] = {}
var _spent_us := 0


## `start` asks for one (item: String) -> void.
func _init(start: Callable) -> void:
	_start = start


## Takes them in their order, without those already waiting, and asks at once for as many as this picture has time for.
func add(items: Array[String]) -> void:
	for item in items:
		if not _queued.has(item):
			_queued[item] = true
			_queue.append(item)
	_go()


## Call once a picture.
func next_picture() -> void:
	_go()
	_spent_us = 0


func is_empty() -> bool:
	return _queue.is_empty()


func _go() -> void:
	while not _queue.is_empty() and _spent_us < picture_us:
		var from := Time.get_ticks_usec()
		var item: String = _queue.pop_front()
		_queued.erase(item)
		_start.call(item)
		_spent_us += Time.get_ticks_usec() - from
