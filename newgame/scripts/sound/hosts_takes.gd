## The hosts' recordings: which takes of each line the folder has, loaded ahead on a thread, and which one comes next.
## What is not there, or not loaded yet, is left out without a word.
extends RefCounted

const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const Bag := preload("res://scripts/sound/sound_bag.gd")
const AskAhead := preload("res://scripts/sound/ask_ahead.gd")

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
var _ahead: AskAhead


func _init() -> void:
	_ahead = AskAhead.new(_find)


## Looks for these lines' takes and asks for them, a few a picture; collect(), once a picture, goes on and takes them
## as they come.
func ask(slugs: Array[String]) -> void:
	var wanted: Array[String] = []
	for slug in slugs:
		if not _paths.has(slug):
			_paths[slug] = []
			for number in range(1, TAKES_MOST + 1):
				wanted.append(FOLDER.path_join("%s-%d.ogg" % [slug, number]))
	_ahead.add(wanted)


func _find(path: String) -> void:
	if not exists.call(path):
		return
	var slug := path.get_file().get_basename().rsplit("-", true, 1)[0]
	_paths[slug].append(path)
	# Its turns are dealt anew, over all it has now.
	_bags.erase(slug)
	# It may still be loading from before a let_go().
	if not _waiting.has(path):
		_waiting.append(path)
		loader.start(path)


## Lets the recordings go. A load already begun is still taken, as the engine asks, and then dropped.
func let_go() -> void:
	_ahead = AskAhead.new(_find)
	_paths.clear()
	_bags.clear()
	_streams.clear()


## Whether every line wanted so far has been looked for.
func all_asked() -> bool:
	return _ahead.is_empty()


func collect() -> void:
	_ahead.next_picture()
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
