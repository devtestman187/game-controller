## The one loader of all sound files: each that has come is handed on once, one that cannot be read is left out, and a
## picture does not ask after everything that is still being read. And the sounds' lists are as long as the game's limits.
extends "res://tests/case.gd"

const SoundFiles := preload("res://scripts/sound/sound_files.gd")
const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const EngineList := preload("res://scripts/sound/engine_list.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")
const Limits := preload("res://scripts/limits.gd")
const Engines := preload("res://scripts/sound/engine_sounds.gd")
const PlayerLook := preload("res://scripts/player_look.gd")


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


# 20 files, the first 6 never come. The 14 behind them are in, and 2 looks a picture go round those: all in 7 pictures.
func test_files_that_are_in_do_not_wait_behind_older_ones() -> void:
	var files := _files()
	var paths: Array[String] = []
	for i in 20:
		paths.append("file-%d" % i)
	files.ask(paths)
	_loader.ready.assign(paths.slice(6))
	for picture in 7:
		files.next_picture()
	eq(_came, paths.slice(6), "come")


func test_a_file_nobody_has_is_not_asked_for() -> void:
	var files := _files(func(path: String) -> bool: return path != "b")
	files.ask(["a", "b"] as Array[String])
	eq(_loader.asked, ["a"] as Array[String], "asked for")


func test_every_car_of_a_race_has_an_engine_pitch_of_its_own() -> void:
	var pitches: Dictionary[float, bool] = {}
	for pitch in EngineList.SEAT_PITCH:
		pitches[pitch] = true
	eq(pitches.size(), Limits.RACE_CARS, "pitches")


func test_every_animal_a_player_can_pick_has_an_engine() -> void:
	var with_engine: Array[String] = []
	with_engine.assign(EngineList.TYPE_OF.keys())
	with_engine.sort()
	var animals := PlayerLook.ANIMALS.duplicate()
	animals.sort()
	eq(with_engine, animals, "animals with an engine")


# A dog's car and a frog's boat have 6 loops each: they are the first 12, and nothing is asked for twice.
func test_the_engines_of_who_plays_are_asked_for_first() -> void:
	var engines := Engines.new()
	var fake := SlowLoader.new()
	engines.loader = fake
	engines.load_ahead(["dog", "frog", "dog"] as Array[String])
	eq(fake.asked.slice(0, 12), EngineList.paths("car") + EngineList.paths("boat"), "the first 12")
	eq(fake.asked.size(), 48, "and the rest after them")
	engines.free()


# A list that lags behind the game's animals costs that animal its own engine, not everybody theirs.
func test_an_animal_the_engines_do_not_know_has_the_car_s_and_all_still_load() -> void:
	var engines := Engines.new()
	var fake := SlowLoader.new()
	engines.loader = fake
	engines.load_ahead(["unicorn", "frog"] as Array[String])
	eq(fake.asked.slice(0, 12), EngineList.paths("car") + EngineList.paths("boat"), "asked for first")
	eq(fake.asked.size(), 48, "all 8 engines of 6 loops")
	engines.free()


func test_every_player_color_has_a_word_for_the_hosts() -> void:
	eq(Line.COLOR_WORDS.size(), Limits.PLAYER_COLORS, "color words")
