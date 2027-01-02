## What the player on the host's own device ("Play here") does with its controls is counted as a joined phone's is, only
## with the host's yes; keys count presses only; paused time is no play time.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const ShapeScene := preload("res://scripts/shape/shape_scene.gd")
const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const PhoneStats := preload("res://scripts/stats/phone_stats.gd")
const Message := preload("res://scripts/join/message.gd")
const AloneHost := preload("res://scripts/party/screens/alone_host.gd")

const SCREEN := Vector2i(844, 390)
## On the left half, clear of the corner's buttons.
const LEFT_HALF := Vector2(200, 250)
const FRAME_MS := 100
## One picture's seconds.
const FRAME_S := 0.1
const SHAPE_FRAME_S := 0.05
const NOTHING: Dictionary = {"share": false, "touch": {}}

var SAVE := run_path("host_device.json")
var NAME := run_path("host_device_name.json")

var page: Page
var _save := ""
var _name := ""


func unmount() -> void:
	super()
	if page != null:
		HostPage.default_save_path = _save
		NameFile.default_path = _name
		page = null


## A phone's title, then "Play here" up to setup, with a host that only steps when a test says so.
func _to_setup(answer: String) -> void:
	if answer != "":
		SharingFile.new().answer_stats(answer == "yes")
	_save = HostPage.default_save_path
	_name = NameFile.default_path
	HostPage.default_save_path = SAVE
	NameFile.default_path = NAME
	NameFile.new().keep("Mia")
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.PHONE
	page.safe = Rect2(Vector2.ZERO, SCREEN)
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	page.race_file = FakeRaceFile.new()
	await mount(page, SCREEN)
	await _press(page.title, "Play")
	await _press(page, "Done")
	await _press(page.lobby, "Start")
	page.host.set_process(false)


func _press(on: Control, node_name: String) -> void:
	var button := on.find_child(node_name, true, false) as Button if on != null else null
	check(button != null and button.is_visible_in_tree(), "a button " + node_name)
	if button != null:
		button.pressed.emit()
	await settle()


func _party() -> Party:
	return page.host.party_host.party


## The one player's record, as the party's record will read it.
func _kept() -> Dictionary:
	return page.host.server.stats.of(1)


func _game_of(kind: String) -> Dictionary:
	var games: Dictionary = _kept().get("touch", {})
	return games.get(kind, {})


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)


## Pictures until the phase is `phase`; how many of them ended in a game that was not paused.
func _to_phase(phase: Party.Phase) -> int:
	var played := 0
	for i in RACE_MOST_PICTURES:
		if _party().phase == phase:
			break
		page.host.picture(FRAME_MS)
		if _party().phase == Party.Phase.GAME and not _party().paused:
			played += 1
	await settle()
	eq(_party().phase, phase, "phase")
	return played


## A quick Rally that drives: past its card and its count. Returns the pictures of play so far.
func _to_driving() -> int:
	var kinds: Array[int] = [Result.Game.RALLY]
	_party().offered = kinds
	one_quick_lap(page.host)
	await _press(page.setup, "Start")
	var played := await _to_phase(Party.Phase.GAME)
	_pictures(40)
	return played + 40


func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = down
	page.get_viewport().push_input(e)


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = down
	page.get_viewport().push_input(e)


## The left half held for 5 pictures: 0.5 s.
func _hold_left_half() -> void:
	_touch(LEFT_HALF, true)
	_pictures(5)
	_touch(LEFT_HALF, false)
	_pictures(1)


## Past the card into a Shape Race that is being played; null, and a failed check, when none is.
func _to_shape() -> ShapeScene:
	await _press(page.setup, "Start")
	var first: Array[int] = [Result.Game.SHAPE_RACE, Result.Game.RALLY]
	_party().kinds = first
	past_goal(_party())
	page.host.picture(FRAME_MS)
	await settle()
	await _to_phase(Party.Phase.GAME)
	var scene: ShapeScene = page.get("shape")
	check(scene != null, "the Shape Race is on the screen")
	if scene == null:
		return null
	scene.set_process(false)
	for i in int(4.0 / SHAPE_FRAME_S):
		scene._process(SHAPE_FRAME_S)
	eq(scene.flow.screen, Flow.Screen.PLAY, "playing")
	await settle()
	return scene


func _end_shape() -> void:
	var alone: AloneHost = page.host
	alone.shape_done(true)
	_pictures(1)
	await settle()


func test_a_yes_counts_a_race_of_the_player_on_this_device() -> void:
	await _to_setup("yes")
	await _to_driving()
	_hold_left_half()
	await _to_phase(Party.Phase.RESULTS)
	eq(_kept().get("share"), true, "the host's own answer")
	var rally := _game_of("rally")
	eq([rally.get("t"), rally.get("pr"), rally.get("hs")], [1, {"left": 1}, {"left": 0.5}], "one finger, 0.5 s")


func test_a_yes_counts_a_shape_game_of_the_player_on_this_device() -> void:
	await _to_setup("yes")
	var scene: ShapeScene = await _to_shape()
	if scene == null:
		return
	var grab := (scene.pad.grab as Control).get_global_rect().get_center()
	_touch(grab, true)
	_pictures(5)
	_touch(grab, false)
	await _end_shape()
	var shape := _game_of("shape")
	eq([shape.get("t"), shape.get("pr"), shape.get("hs")], [1, {"grab": 1}, {"grab": 0.5}], "Grab, 0.5 s")


func _a_race_counts_nothing(answer: String) -> void:
	await _to_setup(answer)
	await _to_driving()
	_hold_left_half()
	_key(KEY_LEFT, true)
	_key(KEY_LEFT, false)
	await _to_phase(Party.Phase.RESULTS)
	eq(_kept(), NOTHING, "answer '%s'" % answer)


func test_no_answer_counts_nothing() -> void:
	await _a_race_counts_nothing("")


func test_a_no_counts_nothing() -> void:
	await _a_race_counts_nothing("no")


func test_a_damaged_answer_counts_nothing() -> void:
	var file := FileAccess.open(SharingFile.default_path, FileAccess.WRITE)
	file.store_string('{"version": 1, "stats": "ye')
	file.close()
	await _a_race_counts_nothing("")


func test_a_yes_turned_to_no_drops_the_counts() -> void:
	await _to_setup("yes")
	await _to_driving()
	_hold_left_half()
	await _to_phase(Party.Phase.RESULTS)
	check(not _game_of("rally").is_empty(), "counted with the yes")
	SharingFile.new().answer_stats(false)
	_pictures(1)
	eq(_kept(), NOTHING, "dropped at the no")


func test_a_no_in_the_middle_of_a_game_keeps_nothing_of_it() -> void:
	await _to_setup("yes")
	await _to_driving()
	_hold_left_half()
	SharingFile.new().answer_stats(false)
	_pictures(1)
	_hold_left_half()
	await _to_phase(Party.Phase.RESULTS)
	eq(_kept(), NOTHING, "nothing")


func test_keys_count_presses_only_in_a_race() -> void:
	await _to_setup("yes")
	await _to_driving()
	_key(KEY_LEFT, true)
	_pictures(5)
	_key(KEY_LEFT, false)
	await _to_phase(Party.Phase.RESULTS)
	var rally := _game_of("rally")
	var held: Dictionary = rally.get("hs", {})
	eq([rally.get("t"), rally.get("pr")], [0, {"left": 1}], "a press and no touch")
	eq(float(held.get("left", 0.0)), 0.0, "no held time")


func test_keys_count_presses_only_in_a_shape_game() -> void:
	await _to_setup("yes")
	var scene: ShapeScene = await _to_shape()
	if scene == null:
		return
	_key(KEY_SPACE, true)
	_pictures(5)
	_key(KEY_SPACE, false)
	await _end_shape()
	var shape := _game_of("shape")
	var held: Dictionary = shape.get("hs", {})
	eq([shape.get("t"), shape.get("pr")], [0, {"grab": 1}], "a press and no touch")
	eq(float(held.get("grab", 0.0)), 0.0, "no held time")


func test_a_pause_adds_no_play_seconds_on_this_device() -> void:
	await _to_setup("yes")
	var played := await _to_driving()
	_party().pause(1)
	# 10 s of pause.
	_pictures(100)
	check(_party().paused, "paused")
	_party().go_on()
	played += await _to_phase(Party.Phase.RESULTS)
	var ps: float = _game_of("rally").get("ps", 0.0)
	check(absf(ps - played * FRAME_S) < FRAME_S * 2.0, "played %s s, counted %s" % [played * FRAME_S, ps])


func test_a_pause_adds_no_play_seconds_on_a_joined_phone() -> void:
	SharingFile.new().answer_stats(true)
	var phone := PhoneStats.new()
	var said: Array[Message] = []
	phone.say = func(message: Message) -> bool:
		said.append(message)
		return true
	var party := Message.party()
	party.phase = Message.PARTY_GAME
	party.kind = Message.KIND_RALLY
	phone.heard_party(party)
	var buttons: Dictionary[String, Rect2] = {"left": Rect2(0, 0, 10, 10)}
	phone.counts.begin(Vector2(SCREEN), buttons)
	phone.counts.step(1.0)
	party.paused = true
	phone.heard_party(party)
	phone.counts.step(5.0)
	party.paused = false
	phone.heard_party(party)
	phone.counts.step(1.0)
	party.phase = Message.PARTY_RESULTS
	phone.heard_party(party)
	var seconds: Array = []
	for message: Message in said:
		if message.data.has("ps"):
			seconds.append(message.data["ps"])
	# 1 s before the pause and 1 s after it.
	eq(seconds, [2.0], "play seconds")


func test_a_new_party_clears_this_devices_counts() -> void:
	await _to_setup("yes")
	await _to_driving()
	_hold_left_half()
	await _to_phase(Party.Phase.RESULTS)
	check(not _game_of("rally").is_empty(), "counted")
	_party().end_party()
	_pictures(1)
	eq(_party().phase, Party.Phase.END, "the end")
	_party().fresh()
	_pictures(1)
	eq(_kept(), {"share": true, "touch": {}}, "the yes stays, the counts are gone")
