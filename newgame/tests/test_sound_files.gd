## The one loader of all sound files: each that has come is handed on once, one that cannot be read is left out, and a
## picture does not ask after everything that is still being read. And the sounds' lists are as long as the game's limits.
extends "res://tests/case.gd"

const SoundFiles := preload("res://scripts/sound/sound_files.gd")
const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const EngineList := preload("res://scripts/sound/engine_list.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")
const Limits := preload("res://scripts/limits.gd")


## Files are being read until the test says they are in.
class SlowLoader extends "res://tests/fake_music_loader.gd":
	var ready: Array[String] = []
	var looks := 0

	func state(path: String) -> State:
		looks += 1
		if broken.has(path):
			return State.FAILED
		return State.READY if ready.has(path) else State.LOADING


var _loader: SlowLoader
var _came: Array[String] = []


func _files(wanted := Callable()) -> SoundFiles:
	var out := SoundFiles.new(func(path: String, _stream: AudioStream) -> void: _came.append(path), wanted)
	_loader = SlowLoader.new()
	out.loader = _loader
	return out


func test_what_has_come_is_handed_on_once_and_a_broken_file_is_left_out() -> void:
	var files := _files()
	files.ask(["a", "b", "c"] as Array[String])
	files.next_picture()
	eq(_came, [] as Array[String], "still being read")
	_loader.ready.assign(["a", "c"])
	_loader.broken.assign(["b"])
	files.next_picture()
	files.next_picture()
	eq(_came, ["a", "c"] as Array[String], "come")
	eq(_loader.taken, ["a", "c"] as Array[String], "taken from the loader")


# 20 files on their way: the first 4 are looked at, and the 5th once the first has come.
func test_a_picture_looks_at_the_oldest_four_only() -> void:
	var files := _files()
	var paths: Array[String] = []
	for i in 20:
		paths.append("file-%d" % i)
	files.ask(paths)
	files.next_picture()
	eq(_loader.looks, 4, "looks in a picture with nothing in")
	_loader.ready.assign(paths)
	files.next_picture()
	eq(_came, paths, "all in: all come in one picture, in their order")


func test_a_file_nobody_has_is_not_asked_for() -> void:
	var files := _files(func(path: String) -> bool: return path != "b")
	files.ask(["a", "b"] as Array[String])
	eq(_loader.asked, ["a"] as Array[String], "asked for")


func test_every_car_of_a_race_has_an_engine_pitch_of_its_own() -> void:
	var pitches: Dictionary[float, bool] = {}
	for pitch in EngineList.SEAT_PITCH:
		pitches[pitch] = true
	eq(pitches.size(), Limits.RACE_CARS, "pitches")


func test_every_player_color_has_a_word_for_the_hosts() -> void:
	eq(Line.COLOR_WORDS.size(), Limits.PLAYER_COLORS, "color words")
