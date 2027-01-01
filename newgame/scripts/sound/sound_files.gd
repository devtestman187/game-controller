## Sound files on their way: asked for a few a picture, read on a thread, and handed on as they come. One that cannot be
## read is left out with a warning.
extends RefCounted

const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const AskAhead := preload("res://scripts/sound/ask_ahead.gd")

## A picture looks at the oldest requests until this many of them are still being read: those after them were asked for
## later. Each look asks the engine.
const LOADING_MOST := 4

var loader := MusicLoader.new()

## Gets each file that has come (path: String, stream: AudioStream) -> void.
var _arrived: Callable
## Whether a file is to be read at all (path: String) -> bool; asked right before. Not set, every one is.
var _wanted: Callable
var _ahead: AskAhead
## Asked for and not come yet, the oldest first.
var _waiting: Array[String] = []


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
	var loading := 0
	while loading < _waiting.size() and loading < LOADING_MOST:
		# Those before it are still being read.
		var path := _waiting[loading]
		var state := loader.state(path)
		if state == MusicLoader.State.LOADING:
			loading += 1
			continue
		_waiting.remove_at(loading)
		if state == MusicLoader.State.FAILED:
			push_warning("cannot load the sound " + path)
		else:
			_arrived.call(path, loader.take(path))


func _start(path: String) -> void:
	if (_wanted.is_valid() and not _wanted.call(path)) or _waiting.has(path):
		return
	_waiting.append(path)
	loader.start(path)
