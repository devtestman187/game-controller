## Base of the big screen's Pause tests: a party of one up to any phase, and Pause opened over it.
extends "res://tests/join_net_case.gd"

const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const Graphics := preload("res://scripts/graphics.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
const FRAME_MS := 100
## The card lasts 3 s and the race's start count 3 s: 70 pictures of 100 ms are past both.
const DRIVING_PICTURES := 70
## Far past the end of a one-lap race.
const MOST_PICTURES := 1000

var page: Page
## How many play: one, unless a test is about what two or more see.
var players := 1
var _port := 0
var _save := ""


func unmount() -> void:
	super()
	if page != null:
		HostPage.default_port = _port
		HostPage.default_save_path = _save
		page = null
	server = null


## The party on the card of its first game, with `players` of them, on a host that only steps when a test says so. With a
## `goal_ms` it stops on the goal, shown that long.
func _to_card(screen: Array = SCREENS[1], kind := Page.Kind.BIG, goal_ms := 0) -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_pause.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = screen[1]
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	await mount(page, screen[0])
	if kind != Page.Kind.TV:
		page.title.main.pressed.emit()
	page.host.set_process(false)
	_party().join(1, 1)
	_party().player(1).name = "Leo"
	for seat in range(2, players + 1):
		_party().join(seat, seat).name = "Ava"
	page.host.party_host.options.laps = 1
	page.host.party_host.options.car_speed = 5.0
	page.lobby.refresh()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	if goal_ms == 0:
		past_goal(_party())
	else:
		_party().goal_length_ms = goal_ms
	await _pictures(1)


func _to_phase(phase: Party.Phase) -> void:
	for i in MOST_PICTURES:
		if _party().phase == phase:
			break
		page.host.picture(FRAME_MS)
	await settle()
	eq(_party().phase, phase, "phase")


func _to_driving() -> void:
	for i in DRIVING_PICTURES:
		page.host.picture(FRAME_MS)
	await settle()


func _to_board() -> void:
	_party().skip()
	await _pictures(1)


func _party() -> Party:
	return page.host.party_host.party


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)
	await settle()


## A phone's pause (1) or the big screen's own (Party.SCREEN), then the picture that shows it. False, and a failed
## check, when no Pause is there.
func _paused_by(actor: int) -> bool:
	check(Asks.take(_party(), actor, Asks.What.PAUSE, _party().turn), "paused")
	await _pictures(1)
	check(page.pause != null and page.pause.is_visible_in_tree(), "a Pause is open")
	return page.pause != null


func _focus() -> Control:
	return page.get_viewport().gui_get_focus_owner()


func _click(at: Vector2) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func _key(code: Key) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()
