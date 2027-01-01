## The game's code and scenes, read on a thread after the app's first picture (loading_screen.gd), one path after the
## other so that a bar can follow. What is read is held for the run: a page then opens without reading anything.
extends RefCounted

## What the start page does not preload, leaves first, so that no one step is much longer than the rest.
const PAGES: Array[String] = [
	"res://scripts/effects_ahead.gd",
	"res://scripts/rally/rally_sim.gd",
	"res://scripts/race/race_world.gd",
	"res://scripts/race/race_cars.gd",
	"res://scripts/race/race_party_view.gd",
	"res://scenes/race.tscn",
	"res://scripts/shape/shape_reveal.gd",
	"res://scenes/shape.tscn",
	"res://scripts/house/house_town.gd",
	"res://scripts/party/party_host.gd",
	"res://scripts/party/screens/rally_page.gd",
	"res://scripts/party/screens/shape_page.gd",
	"res://scripts/party/screens/phone_page.gd",
	"res://scripts/party/screens/phone_gate.gd",
	"res://scenes/join.tscn",
	"res://scenes/party.tscn",
	"res://scenes/speed.tscn",
	"res://scripts/results_view.gd",
]

## What a TV does not show: a phone's side of a party, and the test pages (read when one is opened). Reading the
## phone's page alone takes about a quarter of the list's time.
const NOT_ON_A_TV: Array[String] = [
	"res://scripts/party/screens/phone_page.gd",
	"res://scripts/party/screens/phone_gate.gd",
	"res://scenes/join.tscn",
	"res://scenes/speed.tscn",
]

## What was read, held for the run.
static var held: Array[Resource] = []

var _paths: Array[String]
var _next := 0
var _asked := false


## The list a device reads behind its title.
static func pages(tv: bool) -> Array[String]:
	if not tv:
		return PAGES
	return PAGES.filter(func(path: String) -> bool: return not NOT_ON_A_TV.has(path))


func _init(paths: Array[String] = []) -> void:
	_paths = paths


## Moves on: takes what has arrived and asks for the next in the same picture. True once every path is in or passed
## over. A page opened before that reads what it needs by itself.
func poll() -> bool:
	if _next >= _paths.size():
		return true
	var path := _paths[_next]
	if not _asked:
		_asked = ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path) == OK
		if not _asked:
			_pass_over(path)
		return _next >= _paths.size()
	match ResourceLoader.load_threaded_get_status(path):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		ResourceLoader.THREAD_LOAD_LOADED:
			_take(path)
			return poll()
		_:
			_pass_over(path)
	return _next >= _paths.size()


## Takes what was asked for and has not been taken, waiting if it must, so that the app can close in the middle of
## reading with nothing left over.
func stop() -> void:
	if _asked:
		_take(_paths[_next])


func _take(path: String) -> void:
	var read := ResourceLoader.load_threaded_get(path)
	if not held.has(read):
		held.append(read)
	_next += 1
	_asked = false


## How much is in, 0 to 1.
func share() -> float:
	return 1.0 if _paths.is_empty() else float(_next) / _paths.size()


func _pass_over(path: String) -> void:
	push_warning("loading could not read " + path)
	_next += 1
	_asked = false
