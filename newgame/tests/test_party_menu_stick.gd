## The big screen's menus worked with a pad's stick and with arrow keys, sent through Input as real ones are, since
## the engine's own move of the focus asks Input what was just pressed. One push or press moves one button.
extends "res://tests/join_net_case.gd"

const Setup := preload("res://scripts/party/screens/setup_page.gd")
const More := preload("res://scripts/party/screens/more_page.gd")
const Settings := preload("res://scripts/party/screens/settings_page.gd")
const Pause := preload("res://scripts/party/screens/pause_page.gd")
const GoOn := preload("res://scripts/party/screens/go_on_page.gd")
const NamePage := preload("res://scripts/party/screens/name_page.gd")
const Look := preload("res://scripts/party/screens/look_page.gd")
const Lobby := preload("res://scripts/party/screens/lobby_page.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const Shell := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const NameFile := preload("res://scripts/party/name_file.gd")

const SCREEN := Vector2i(1280, 800)
## Every page by name.
const PAGES: Array[String] = ["setup", "more", "settings", "pause", "go_on", "name"]

var _size_before := Vector2i.ZERO
var _host: HostPage


## Stands for a game behind the menus: what it hears of the stick's sideways axis.
class StickCounter extends Node:
	var moves: Array[float] = []

	func _input(event: InputEvent) -> void:
		var motion := event as InputEventJoypadMotion
		if motion != null and motion.axis == JOY_AXIS_LEFT_X:
			moves.append(motion.axis_value)


func unmount() -> void:
	# Input is the whole process's: a stick left pushed stays pushed for every test file after this one.
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var rest := InputEventJoypadMotion.new()
		rest.axis = axis
		Input.parse_input_event(rest)
	Input.flush_buffered_events()
	if _host != null:
		_host.get_parent().remove_child(_host)
		_host.free()
		_host = null
	server = null
	super()
	if _size_before != Vector2i.ZERO:
		tree.root.size = _size_before
		_size_before = Vector2i.ZERO


func _new_page(which: String) -> Control:
	if which == "setup":
		return Setup.new()
	if which == "more":
		var more := More.new()
		more.race_file = FakeRaceFile.new('{"laps": 3}')
		return more
	if which == "settings":
		var graphics := Graphics.new(FakeGraphicsFile.new(""), func() -> float: return 120.0, Graphics.Kind.MOBILE,
				FakeGpu.new())
		return Settings.new(false, graphics, FakeRaceFile.new(), FakeGraphicsFile.new(""), NameFile.new())
	if which == "title":
		# A phone's title has three ways in, in one row; its shell hears the stick too.
		var shell := (load("res://scenes/party.tscn") as PackedScene).instantiate() as Shell
		shell.kind = Shell.Kind.PHONE
		shell.graphics = Graphics.new(FakeGraphicsFile.new(""))
		return shell
	var simple: Dictionary[String, GDScript] = {"pause": Pause, "go_on": GoOn, "name": NamePage, "look": Look,
			"lobby": Lobby}
	return simple[which].new()


## The page alone in the window itself, laid out and shown as its shell shows it.
func _open(which: String) -> Control:
	# A second page over the first keeps the window's own size.
	if _size_before == Vector2i.ZERO:
		_size_before = tree.root.size
	tree.root.size = SCREEN
	var page := _new_page(which)
	tree.root.add_child(page)
	_mounted.append(page)
	await settle()
	if which == "title":
		return page
	page.call("lay_out", Rect2(Vector2.ZERO, SCREEN))
	if which == "setup":
		_start_host()
		(page as Setup).show_host(_host)
	elif which == "lobby":
		_start_host()
		var town := TownGate.new()
		town.set_shown(false)
		page.add_child(town)
		(page as Lobby).tv = true
		(page as Lobby).show_host(_host, town)
	elif which == "go_on":
		(page as GoOn).focus_start()
	elif which == "name":
		(page as NamePage).open("Mia")
	elif which == "look":
		(page as Look).open()
	elif which == "pause":
		var told := Message.new()
		told.phase = "game"
		told.lead = true
		(page as Pause).show_told(told, true, null)
	else:
		page.call("show_page")
	await settle()
	return page


func _start_host() -> void:
	_host = HostPage.new()
	_host.port = 0
	_host.save_path = run_path("menu_stick_party.json")
	tree.root.add_child(_host)
	check(_host.start(), "hosting")
	_host.open_party()
	_host.set_process(false)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await tree.process_frame


# The focused button after each of these values of the stick.
func _seen(axis: JoyAxis, values: Array[float]) -> Array[Control]:
	var out: Array[Control] = []
	for value in values:
		var event := InputEventJoypadMotion.new()
		event.axis = axis
		event.axis_value = value
		await _send(event)
		out.append(tree.root.gui_get_focus_owner())
	return out


# Where a walk starts and which way it goes: down from Back, or up from "Keep playing" at the foot of Pause.
func _down_from(page: Control, which: String) -> Array:
	var at := page.find_child("KeepPlaying" if which == "pause" else "Back", true, false) as Control
	if at == null:
		at = (page as Pause).keep
	at.grab_focus()
	await settle()
	return [at, SIDE_TOP if which == "pause" else SIDE_BOTTOM, -1.0 if which == "pause" else 1.0]


# The next two buttons that way, both new, or the page could not show a step too many.
func _next_two(at: Control, side: Side, which: String) -> Array[Control]:
	var one := at.find_valid_focus_neighbor(side)
	var two := one.find_valid_focus_neighbor(side)
	check(one != at and two != one, which + " has two steps that way")
	return [one, two]


func _names(buttons: Array[Control]) -> Array:
	return buttons.map(func(b: Control) -> String: return str(b.name))


func _compare(got: Array[Control], want: Array[Control], what: String) -> void:
	eq(_names(got), _names(want), what)


func test_a_stick_dithering_up_or_down_moves_one_button() -> void:
	for which in PAGES:
		var page := await _open(which)
		var walk: Array = await _down_from(page, which)
		var next := _next_two(walk[0], walk[1], which)
		var way: float = walk[2]
		# 0.5 is where a push begins; 0.45 and 0.35 are under it but not at rest.
		var values: Array[float] = [0.55 * way, 0.45 * way, 0.55 * way, 0.35 * way, 0.55 * way]
		var one: Control = next[0]
		_compare(await _seen(JOY_AXIS_LEFT_Y, values), [one, one, one, one, one] as Array[Control], which)
		unmount()


func test_one_push_moves_one_button_and_the_next_push_moves_again() -> void:
	for which in PAGES:
		var page := await _open(which)
		var walk: Array = await _down_from(page, which)
		var next := _next_two(walk[0], walk[1], which)
		var way: float = walk[2]
		# Rising through the dead zone, held, easing off, at rest (0.2), then a second push.
		var values: Array[float] = [0.3 * way, 0.6 * way, 1.0 * way, 1.0 * way, 0.4 * way, 0.2 * way, 1.0 * way, 0.0]
		var at: Control = walk[0]
		var one: Control = next[0]
		var two: Control = next[1]
		_compare(await _seen(JOY_AXIS_LEFT_Y, values),
				[at, one, one, one, one, one, two, two] as Array[Control], which)
		unmount()


func test_a_stick_dithering_left_or_right_moves_one_button() -> void:
	# The cards of setup, the color sets of Settings, the ways in and the picking page's tiles are rows of three or more.
	for row: Array in [["setup", "Short"], ["settings", ""], ["title", "Play"], ["look", "Animal0"]]:
		var which: String = row[0]
		var page := await _open(which)
		var at := tree.root.gui_get_focus_owner() as Control
		if row[1] != "":
			at = page.find_child(row[1], true, false) as Control
		at.grab_focus()
		var next := _next_two(at, SIDE_RIGHT, which)
		var one: Control = next[0]
		_compare(await _seen(JOY_AXIS_LEFT_X, [0.55, 0.45, 0.55] as Array[float]),
				[one, one, one] as Array[Control], which)
		unmount()


## A TV's lobby with no player has nothing focused: the first push finds Settings, and more of it does not go on to Back.
func test_a_dithering_first_push_in_a_tv_lobby_stays_on_settings() -> void:
	var page := await _open("lobby")
	check(tree.root.gui_get_focus_owner() == null, "nothing focused at first")
	var settings := page.find_child("Settings", true, false) as Control
	_compare(await _seen(JOY_AXIS_LEFT_X, [0.55, 0.45, 0.55] as Array[float]),
			[settings, settings, settings] as Array[Control], "lobby")


## A game reads every move of the stick while the menus are hidden, and none is kept from it.
func test_a_hidden_menu_keeps_no_move_of_the_stick_from_what_is_behind_it() -> void:
	var game := StickCounter.new()
	tree.root.add_child(game)
	_mounted.append(game)
	for which: String in ["go_on", "name", "look", "setup"]:
		var page := await _open(which)
		game.moves.clear()
		var values: Array[float] = [0.75, 0.25, 0.75, 1.0]
		await _seen(JOY_AXIS_LEFT_X, values)
		eq(game.moves, [0.75, 0.25, 0.75] as Array[float], "seen %s: the last is more of a push" % which)
		page.hide()
		game.moves.clear()
		await _seen(JOY_AXIS_LEFT_X, values)
		eq(game.moves, values, "hidden " + which)
		await _seen(JOY_AXIS_LEFT_X, [0.0] as Array[float])
		if _host != null:
			_host.get_parent().remove_child(_host)
			_host.free()
			_host = null


## A stick already pushed when its page comes up has been counted:moving on, or dithering about the push point, moves
## nothing, and the next push after a rest moves one button.
func test_a_stick_held_while_a_page_opens_moves_nothing_until_pushed_again() -> void:
	for which in PAGES:
		var way := -1.0 if which == "pause" else 1.0
		await _seen(JOY_AXIS_LEFT_Y, [0.9 * way] as Array[float])
		var page := await _open(which)
		var walk: Array = await _down_from(page, which)
		var next := _next_two(walk[0], walk[1], which)
		var at: Control = walk[0]
		var one: Control = next[0]
		var values: Array[float] = [0.45 * way, 0.55 * way, 0.95 * way, 0.0, 1.0 * way, 1.0 * way]
		_compare(await _seen(JOY_AXIS_LEFT_Y, values), [at, at, at, at, one, one] as Array[Control], which)
		unmount()


## Pause over Settings while the stick is held: released and pushed, the focus moves once.
func test_a_stick_held_before_pause_covers_settings_moves_once_when_pushed_again() -> void:
	await _open("settings")
	await _seen(JOY_AXIS_LEFT_Y, [0.9] as Array[float])
	var pause := await _open("pause")
	var walk: Array = await _down_from(pause, "pause")
	var next := _next_two(walk[0], walk[1], "pause")
	var at: Control = walk[0]
	var one: Control = next[0]
	var values: Array[float] = [0.0, -1.0, -0.95, -0.45, -0.55]
	_compare(await _seen(JOY_AXIS_LEFT_Y, values), [at, one, one, one, one] as Array[Control], "pause over settings")


func test_each_arrow_press_moves_one_button() -> void:
	for which in PAGES:
		var page := await _open(which)
		var walk: Array = await _down_from(page, which)
		var next := _next_two(walk[0], walk[1], which)
		var seen: Array[Control] = []
		for i in 2:
			for down: bool in [true, false]:
				var event := InputEventKey.new()
				event.keycode = KEY_UP if which == "pause" else KEY_DOWN
				event.physical_keycode = event.keycode
				event.pressed = down
				await _send(event)
			seen.append(tree.root.gui_get_focus_owner())
		_compare(seen, next, which)
		unmount()
