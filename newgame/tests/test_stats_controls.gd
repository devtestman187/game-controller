## What a joined phone counts of its own controls reaches the host at each game's end, and only with a yes: the race's
## two halves, Shape Race's stick and Grab, and the choices made in "Settings".
extends "res://tests/party_phone_case.gd"

const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const PhoneStats := preload("res://scripts/stats/phone_stats.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const Settings := preload("res://scripts/party/screens/settings_gate.gd")

## On the left half of the first screen, clear of its Back.
const LEFT_HALF := Vector2(200, 250)
## Far enough from there that the stick is at its rim.
const PAST_RIM := Vector2(400, 250)
## Stands for half a second of pictures, so that no test waits for the clock.
const HALF_S := 0.5

var _before: Array = []


func _begin(share: bool) -> void:
	var folder := RunFolder.path
	DirAccess.make_dir_recursive_absolute(folder)
	_before = [SharingFile.default_path, Shell.default_race_file, Settings.default_tuning_path, PhoneStats.settings]
	SharingFile.default_path = folder + "/stats_controls_sharing.json"
	DirAccess.remove_absolute(SharingFile.default_path)
	if share:
		SharingFile.new().answer_stats(true)
	var race_path := folder + "/stats_controls_race.json"
	var race := FileAccess.open(race_path, FileAccess.WRITE)
	race.store_string('{"camera_view": 1.0, "camera_tilt_deg": 60.0}')
	race.close()
	Shell.default_race_file = func() -> RaceFile: return RaceFile.new(race_path)
	Settings.default_tuning_path = folder + "/stats_controls_tuning.json"
	DirAccess.remove_absolute(Settings.default_tuning_path)


func unmount() -> void:
	super()
	if not _before.is_empty():
		SharingFile.default_path = _before[0]
		Shell.default_race_file = _before[1]
		Settings.default_tuning_path = _before[2]
		PhoneStats.settings = _before[3]
		_before = []


func _write_tuning(text: String) -> void:
	var file := FileAccess.open(Settings.default_tuning_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## What the host holds of this phone.
func _kept() -> Dictionary:
	return server.stats.of(_phone().player.client.seat())


## The pictures' step, which the headless run's own are too short to show.
func _pass_half_second() -> void:
	_phone().player.race._process(HALF_S)


func _drag(finger: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = at
	shell.get_viewport().push_input(event)


func _press_left_half() -> void:
	await _frames()
	_touch(0, LEFT_HALF, true)
	_pass_half_second()
	_touch(0, LEFT_HALF, false)
	await _frames()


func _to_shape() -> void:
	await _in_lobby()
	hosting.ask(Asks.What.START, hosting.party.turn)
	var kinds: Array[int] = [Result.Game.SHAPE_RACE]
	hosting.party.kinds = kinds
	past_goal(hosting.party)
	await _heard()
	settle(CARD_PICTURES)
	await _heard()
	eq(hosting.party.phase, Party.Phase.GAME, "game")
	check(_phone().pages.shape.is_visible_in_tree(), "Shape Race's controls show")


func test_a_race_press_reaches_the_host_with_a_yes() -> void:
	_begin(true)
	_write_tuning('{"stick_size": 1.5, "floating_stick": false}')
	await _to_game()
	await _press_left_half()
	await _skip()
	var kept := _kept()
	var games: Dictionary = kept.get("touch", {})
	var rally: Dictionary = games.get("rally", {})
	eq([rally.get("t"), rally.get("pr")], [1, {"left": 1}], "one touch, one press of the left half")
	var held: Dictionary = rally.get("hs", {})
	check(float(held.get("left", 0.0)) >= HALF_S, "held half a second, got %s" % [held])
	check(float(rally.get("ps", 0.0)) >= HALF_S, "half a second of play, got %s" % [rally.get("ps")])
	# Camera 1 is "Far"; 1.5 of the normal stick is 150 percent.
	eq(kept.get("settings"), {"camera": 1, "tilt": 60, "stick": 150, "floating": false}, "the choices")


func test_a_shape_grab_and_the_stick_reach_the_host_with_a_yes() -> void:
	_begin(true)
	await _to_shape()
	await _frames()
	var grab := _seen("GrabButton").get_global_rect().get_center()
	_touch(0, grab, true)
	_touch(0, grab, false)
	_touch(1, LEFT_HALF, true)
	_drag(1, PAST_RIM)
	_pass_half_second()
	_touch(1, PAST_RIM, false)
	await _skip()
	var games: Dictionary = _kept().get("touch", {})
	var shape: Dictionary = games.get("shape", {})
	eq([shape.get("t"), shape.get("pr")], [2, {"grab": 1, "stick": 1}], "two touches: Grab and the stick")
	check(float(shape.get("ss", 0.0)) >= HALF_S, "the stick used half a second, got %s" % [shape.get("ss")])
	check(float(shape.get("se", 0.0)) >= HALF_S, "and at its rim, got %s" % [shape.get("se")])


func test_no_yes_sends_nothing_of_the_controls() -> void:
	_begin(false)
	await _to_game()
	await _press_left_half()
	await _skip()
	eq(_kept(), {"share": false, "touch": {}}, "no answer")
