## Sound files on their way: asked for a few a picture, read on a thread, and handed on as they come. One that cannot be
## read is left out with a warning.
extends RefCounted

const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const AskAhead := preload("res://scripts/sound/ask_ahead.gd")

## A picture looks at the oldest requests until this many of them are still being read, and then at the later ones until
## as many again are, going on where the last picture stopped: a slow file holds nobody back. Each look asks the engine.
const LOADING_MOST := 2

var loader := MusicLoader.new()

## Gets each file that has come (path: String, stream: AudioStream) -> void.
var _arrived: Callable
## Whether a file is to be read at all (path: String) -> bool; asked right before. Not set, every one is.
var _wanted: Callable
var _ahead: AskAhead
## Asked for and not come yet, the oldest first.
var _waiting: Array[String] = []
## The place in it where the next picture goes on.
var _next := 0


func _init(arrived: Callable, wanted := Callable()) -> void:
	_arrived = arrived
	_wanted = wanted
	_ahead = AskAhead.new(_start)


## Asks for these in their order, as many at once as a picture has time for.
func ask(paths: Array[String]) -> void:
	_ahead.add(paths)


## Asked for and still on its way.
func is_coming(path: String) -> bool:
	return _waiting.has(path)


## What is not asked for yet is not asked for any more. What is being read still comes, as the engine wants it taken.
func forget_asked() -> void:
	_ahead = AskAhead.new(_start)


## Call once a picture.
func next_picture() -> void:
	_ahead.next_picture()
	var after_oldest := _take_from(0)
	_next = _take_from(after_oldest if _next >= _waiting.size() else maxi(_next, after_oldest))


## Takes what has come from place `from` on, until LOADING_MOST are still being read; returns the place after those.
func _take_from(from: int) -> int:
	var at := from
	while at < _waiting.size() and at - from < LOADING_MOST:
		var path := _waiting[at]
		var state := loader.state(path)
		if state == MusicLoader.State.LOADING:
			at += 1
			continue
		_waiting.remove_at(at)
		if state == MusicLoader.State.FAILED:
			push_warning("cannot load the sound " + path)
		else:
			_arrived.call(path, loader.take(path))
	return at


func _start(path: String) -> void:
	if (_wanted.is_valid() and not _wanted.call(path)) or _waiting.has(path):
		return
	_waiting.append(path)
	loader.start(path)
