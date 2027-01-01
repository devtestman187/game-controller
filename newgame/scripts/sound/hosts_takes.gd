## The hosts' recordings: which takes of each line the folder has, loaded ahead on a thread, and which one comes next.
## What is not there, or not loaded yet, is left out without a word.
extends RefCounted

const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const Bag := preload("res://scripts/sound/sound_bag.gd")
const SoundFiles := preload("res://scripts/sound/sound_files.gd")

const FOLDER := "res://assets/voices"
## A line has 1 to this many takes, numbered from 1.
const TAKES_MOST := 3

var loader: MusicLoader:
	get:
		return _files.loader
	set(value):
		_files.loader = value
## Whether a recording is there (path: String) -> bool; a test puts its own in.
var exists: Callable = ResourceLoader.exists

var _files := SoundFiles.new(_keep, _find)
## By slug: the takes the folder has, and their turns.
var _paths: Dictionary[String, Array] = {}
var _bags: Dictionary[String, Bag] = {}
var _streams: Dictionary[String, AudioStream] = {}
## By path, of every take looked for: its line's slug.
var _slugs: Dictionary[String, String] = {}
var _rng := RandomNumberGenerator.new()


## Looks for these lines' takes and asks for them, a few a picture; collect(), once a picture, goes on and takes them
## as they come.
func ask(slugs: Array[String]) -> void:
	var wanted: Array[String] = []
	for slug in slugs:
		if not _paths.has(slug):
			_paths[slug] = []
			for number in range(1, TAKES_MOST + 1):
				var path := FOLDER.path_join("%s-%d.ogg" % [slug, number])
				_slugs[path] = slug
				wanted.append(path)
	_files.ask(wanted)


## Whether the folder has this take, which is then its line's.
func _find(path: String) -> bool:
	if not exists.call(path):
		return false
	var slug := _slugs[path]
	_paths[slug].append(path)
	# Its turns are dealt anew, over all it has now.
	_bags.erase(slug)
	return true


## Lets the recordings go. A load already begun is still taken, as the engine asks, and then dropped.
func let_go() -> void:
	_files.forget_asked()
	_paths.clear()
	_bags.clear()
	_streams.clear()
	_slugs.clear()


func collect() -> void:
	_files.next_picture()


func _keep(path: String, stream: AudioStream) -> void:
	if _slugs.has(path):
		_streams[path] = stream


## The next take of the line; null where it has none to play.
func take(slug: String) -> AudioStream:
	var paths: Array = _paths.get(slug, [])
	if paths.is_empty():
		return null
	if not _bags.has(slug):
		_bags[slug] = Bag.new(paths.size(), _rng)
	var path: String = paths[_bags[slug].next()]
	return _streams.get(path)
