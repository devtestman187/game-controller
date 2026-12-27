## Times the longest single picture on each page change of a short party through the real pages: a TV as the big screen
## and two phones over loopback. Each picture is one device's alone (the others stand still and are not drawn), so a
## time is that device's: from the start of its work to the start of the next picture, with no frame cap and no vsync.
## Only words both the code before the town and after it know are used; a page one of them lacks does not come up.
## Prints "STEP|change|game|device|first_ms|max_ms|at|work_ms|draw_ms" for every change (work: the press or the host's
## or phone's own step; draw: the engine's drawing, 0 headless; both of the longest picture) and "LONG|..." for every
## picture over LONG_MS. Run it by itself:
## godot --path newgame [--headless] [--rendering-method gl_compatibility] --script res://tests/measure_page_steps.gd
extends SceneTree

const Case := preload("res://tests/party_whole_case.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const RunFolder := preload("res://tests/run_folder.gd")

const BIG_SIZE := Vector2i(1920, 1080)
const PHONE_SIZE := Vector2i(844, 390)
const PHONE_NAMES: Array[String] = ["Ada", "Ben"]
## One picture's share of the party's time, as at 30 a second: the card then gets as many pictures as on a TV.
const PICTURE_MS := 33
## A race past its first pictures is only waited for.
const FAST_MS := 100
const LINE_MS := 2
const LONG_MS := 50.0
const LIMIT_S := 420.0
const MOST_TICKS := 4000
## Rounds watched: the lobby until its town stands, a new page, the card's first second, the moment past its deafness.
const LOBBY_TICKS := 150
const PAGE_TICKS := 30
const MOMENT_TICKS := 75
const CARD_ENTRY_TICKS := 20
const SEED := 5


class Device:
	var name: String
	var page: Page
	## Null for the big screen, whose picture is the root window's.
	var view: SubViewport


class Worst:
	var first_ms := 0.0
	var max_ms := 0.0
	var at := 0
	var count := 0
	var work_ms := 0.0
	var draw_ms := 0.0


var _case: Case
var _big := Device.new()
var _phones: Array[Device] = []
var _steps: Dictionary[String, Worst] = {}
var _change := "start->lobby"
var _phase := "LOBBY"
var _game := 0
var _draw_from := 0
var _draw_us := 0


func _initialize() -> void:
	create_timer(LIMIT_S).timeout.connect(_give_up.bind("over the time limit"))
	_run.call_deferred()


func _give_up(why: String) -> void:
	_report()
	print("MEASURE-STEPS FAIL %s at %s game %d phase %s" % [why, _change, _game, _phase])
	quit(1)


func _run() -> void:
	_case = Case.new()
	_case.tree = self
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(BIG_SIZE)
	RenderingServer.frame_pre_draw.connect(func() -> void: _draw_from = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _draw_us = Time.get_ticks_usec() - _draw_from)
	for i in 30:
		await process_frame
	print("SETTINGS window=%s renderer=%s headless=%s" % [DisplayServer.window_get_size(),
		RenderingServer.get_current_rendering_method(), DisplayServer.get_name() == "headless"])
	await _open_big()
	for wanted in PHONE_NAMES:
		await _add_phone(wanted)
	await _play()
	_report()
	print("MEASURE-STEPS DONE")
	RunFolder.remove(RunFolder.path)
	quit(0)


## A TV goes from its start straight to the lobby: making its page is the first change.
func _open_big() -> void:
	_big.name = "big"
	await _picture(_big, func() -> void:
		var page: Page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
		page.kind = Page.Kind.TV
		page.safe = Rect2(Vector2.ZERO, BIG_SIZE)
		page.graphics = Graphics.new(FakeGraphicsFile.new(""))
		page.has_touch = func() -> bool: return false
		_big.page = page
		root.add_child(page)
		page.host.set_process(false)
		page.host.rng.seed = SEED
		page.host.party_host.options.laps = 1
		page.host.party_host.options.car_speed = 5.0)
	await _ticks(LOBBY_TICKS)


func _add_phone(wanted: String) -> void:
	_change = "phone joins lobby"
	var phone := Device.new()
	phone.name = "phone%d" % (_phones.size() + 1)
	NameFile.new().keep(wanted)
	phone.view = SubViewport.new()
	phone.view.size = PHONE_SIZE
	root.add_child(phone.view)
	_phones.append(phone)
	await _picture(phone, func() -> void:
		var page: Page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
		page.kind = Page.Kind.PHONE
		page.safe = Rect2(Vector2.ZERO, PHONE_SIZE)
		page.graphics = Graphics.new(FakeGraphicsFile.new(""))
		phone.page = page
		phone.view.add_child(page))
	await _press(phone, "Join")
	var player := _case.joining(phone.page).phone.player
	player.set_process(false)
	var server := _big.page.host.server
	(player.finder as Object).call("say", {"address": "127.0.0.1", "port": server.port(), "name": "Den"})
	await _ticks(PAGE_TICKS)
	player.found_view.code.text = server.code()
	await _picture(phone, player.found_view.join_button.pressed.emit)
	for i in MOST_TICKS:
		if player.client.party() != null:
			break
		await _ticks(1)
	await _ticks(PAGE_TICKS)
	if _case.seen(phone.page, "Done") != null:
		await _press(phone, "Done")
	await _ticks(LOBBY_TICKS if _phones.size() == PHONE_NAMES.size() else PAGE_TICKS)


func _play() -> void:
	_change = "lobby->setup"
	await _press(_big, "Start")
	await _ticks(PAGE_TICKS)
	_change = "setup: Short"
	await _press(_big, "Short")
	await _ticks(PAGE_TICKS)
	await _press(_big, "Start")
	while _phase != "END":
		match _phase:
			"CARD":
				await _ticks(CARD_ENTRY_TICKS)
				if _phase == "CARD":
					_change = "get ready (waiting)"
					await _until_not("CARD", PICTURE_MS)
				await _ticks(PAGE_TICKS)
			"GAME":
				_change = "race (running)"
				await _until_not("GAME", FAST_MS)
				await _ticks(PAGE_TICKS)
			"RESULTS":
				await _press(_big, "Next")
				await _ticks(MOMENT_TICKS)
			"REWARD":
				await _press(_big, "GoOn")
				await _ticks(MOMENT_TICKS)
			"BOARD":
				await _press(_big, "Next game")
			_:
				_give_up("an unknown phase")
				return
	await _ticks(LOBBY_TICKS)


func _until_not(phase: String, delta_ms: int) -> void:
	for i in MOST_TICKS:
		if _phase != phase:
			return
		await _ticks(1, delta_ms)
	_give_up("the phase never ended")


## One picture of the big screen, then one of each phone, this many times.
func _ticks(count: int, delta_ms := PICTURE_MS) -> void:
	for i in count:
		OS.delay_msec(LINE_MS)
		await _picture(_big, func() -> void: _big.page.host.picture(delta_ms))
		for phone in _phones:
			await _picture(phone, func() -> void:
				if phone.page != null and _case.joining(phone.page).phone != null:
					_case.joining(phone.page).phone.player.picture(delta_ms))


func _press(device: Device, node_name: String) -> void:
	var button := _button(device.page, node_name)
	if button == null or button.disabled:
		_give_up("no button %s on %s" % [node_name, device.name])
		await process_frame
		return
	await _picture(device, button.pressed.emit)


## The button that can be seen with this name or these words. The words serve where a label has the button's name,
## so that the engine renames the button (the board's "Next").
func _button(page: Page, named: String) -> Button:
	for node: Node in page.find_children("*", "Button", true, false):
		var button := node as Button
		if (button.name == named or button.text == named) and button.is_visible_in_tree() \
				and not button.is_queued_for_deletion():
			return button
	return null


## This device's picture alone: the others neither run nor are drawn.
func _turn_to(device: Device) -> void:
	var all: Array[Device] = [_big]
	all.append_array(_phones)
	for other in all:
		var on := other == device
		var mode := SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		if other.view != null:
			other.view.render_target_update_mode = mode
		else:
			RenderingServer.viewport_set_update_mode(root.get_viewport_rid(),
				RenderingServer.VIEWPORT_UPDATE_ALWAYS if on else RenderingServer.VIEWPORT_UPDATE_DISABLED)
		if other.page != null:
			other.page.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func _picture(device: Device, work: Callable) -> void:
	_turn_to(device)
	_draw_us = 0
	var from := Time.get_ticks_usec()
	work.call()
	var worked := Time.get_ticks_usec()
	# A race's picture choices cap the frame rate; the cap's sleep is not work.
	Engine.max_fps = 0
	await process_frame
	var ms := (Time.get_ticks_usec() - from) / 1000.0
	_follow_phase()
	_note(device, ms, (worked - from) / 1000.0)


## A change of the party's phase names the change its pictures belong to, the one that made it too.
func _follow_phase() -> void:
	if _big.page == null:
		return
	var party: Party = _big.page.host.party_host.party
	var now: String = Party.Phase.keys()[party.phase]
	if now == _phase:
		return
	_change = "%s->%s" % [_phase, now]
	if now == "GAME":
		_change += " (rally)" if _big.page.rally != null else " (shape race)"
	_phase = now
	if now == "CARD":
		_game += 1


func _note(device: Device, ms: float, work_ms: float) -> void:
	var who := "big" if device == _big else "phone"
	var key := "%s|%d|%s" % [_change, _game, who]
	if not _steps.has(key):
		_steps[key] = Worst.new()
	var worst := _steps[key]
	if device == _big or device == _phones[0]:
		worst.count += 1
	if worst.first_ms == 0.0:
		worst.first_ms = ms
	if ms > worst.max_ms:
		worst.max_ms = ms
		worst.at = worst.count
		worst.work_ms = work_ms
		worst.draw_ms = _draw_us / 1000.0
	if ms > LONG_MS:
		print("LONG|%s|%d|%s|%.1f|%d|%.1f|%.1f" % [_change, _game, device.name, ms, worst.count, work_ms,
			_draw_us / 1000.0])


func _report() -> void:
	for key in _steps:
		var worst := _steps[key]
		print("STEP|%s|%.1f|%.1f|%d|%.1f|%.1f" % [key, worst.first_ms, worst.max_ms, worst.at, worst.work_ms,
			worst.draw_ms])
