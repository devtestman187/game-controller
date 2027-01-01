## The hosts' recordings: which takes of each line the folder has, loaded ahead on a thread, and which one comes next.
## What is not there, or not loaded yet, is left out without a word.
extends RefCounted

const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const Bag := preload("res://scripts/sound/sound_bag.gd")

const FOLDER := "res://assets/voices"
## A line has 1 to this many takes, numbered from 1.
const TAKES_MOST := 3

var loader := MusicLoader.new()
## Whether a recording is there (path: String) -> bool; a test puts its own in.
var exists: Callable = ResourceLoader.exists

## By slug: the takes the folder has, and their turns.
var _paths: Dictionary[String, Array] = {}
var _bags: Dictionary[String, Bag] = {}
var _streams: Dictionary[String, AudioStream] = {}
var _waiting: Array[String] = []
var _rng := RandomNumberGenerator.new()


## Looks for these lines' takes and asks for them; collect() takes them as they come.
func ask(slugs: Array[String]) -> void:
	for slug in slugs:
		if _paths.has(slug):
			continue
		var found: Array[String] = []
		for number in range(1, TAKES_MOST + 1):
			var path := FOLDER.path_join("%s-%d.ogg" % [slug, number])
			if exists.call(path):
				found.append(path)
				# It may still be loading from before a let_go().
				if not _waiting.has(path):
					_waiting.append(path)
					loader.start(path)
		_paths[slug] = found


## Lets the recordings go. A load already begun is still taken, as the engine asks, and then dropped.
func let_go() -> void:
	_paths.clear()
	_bags.clear()
	_streams.clear()


func collect() -> void:
	if _waiting.is_empty():
		return
	for path: String in _waiting.duplicate():
		var state := loader.state(path)
		if state == MusicLoader.State.LOADING:
			continue
		_waiting.erase(path)
		if state == MusicLoader.State.FAILED:
			push_warning("cannot load the voice " + path)
			continue
		var stream := loader.take(path)
		if _wanted(path):
			_streams[path] = stream


func _wanted(path: String) -> bool:
	return _paths.values().any(func(found: Array) -> bool: return found.has(path))


## The next take of the line; null where it has none to play.
func take(slug: String) -> AudioStream:
	var paths: Array = _paths.get(slug, [])
	if paths.is_empty():
		return null
	if not _bags.has(slug):
		_bags[slug] = Bag.new(paths.size(), _rng)
	var path: String = paths[_bags[slug].next()]
	return _streams.get(path)
