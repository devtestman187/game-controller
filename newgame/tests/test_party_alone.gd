## "Play here": one player on this device, through the big screen's pages from setup to the end, with no server and no
## phone, steered as the race alone is, and nothing saved. More's choices reach its race.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Result := preload("res://scripts/party/party_result.gd")

var SAVE := run_path("party_alone.json")
var CHOICES := run_path("party_alone_choices.json")
const SCREEN := Vector2i(844, 390)
const FRAME_MS := 100
## Far past the end of a one-lap race, and of the card before it.
const MOST_PICTURES := 1000
## Rally's points by place among the four cars (the plan's "Points").
const POINTS: Array[int] = [3, 2, 1, 1]
## Laps 10, help Off, speed 2 and one step of 0.25 up.
const PICKS: Array[String] = ["laps_3", "help_0", "car_speed_plus"]

var page: Page
var _save := ""


func unmount() -> void:
	super()
	if page != null:
		HostPage.default_save_path = _save
		page = null


## The shell as a phone's title, with the host's save at SAVE and the name "Mia" kept.
func _title(race_file: RaceFile = null) -> void:
	_save = HostPage.default_save_path
	HostPage.default_save_path = SAVE
	NameFile.new().keep("Mia")
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.PHONE
	page.safe = Rect2(Vector2.ZERO, SCREEN)
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	if race_file != null:
		page.race_file = race_file
	await mount(page, SCREEN)


## "Play here" through its lobby to setup, with a host that only steps when a test says so. False, and a failed check,
## when no setup shows.
func _play_here() -> bool:
	await _press(page.title, "Play")
	await _press(page, "Done")
	await _press(page.lobby, "Start")
	check(page.host != null and page.setup != null, "Play here opens setup")
	if page.host == null or page.setup == null:
		return false
	page.host.set_process(false)
	# These tests are about the Rally; the turns with the Shape Race are test_party_alone_shape's.
	var rally: Array[int] = [Result.Game.RALLY]
	_party().offered = rally
	return true


func _press(on: Control, node_name: String) -> void:
	var button := on.find_child(node_name, true, false) as Button if on != null else null
	check(button != null and button.is_visible_in_tree(), "a button " + node_name)
	if button != null:
		button.pressed.emit()
	await settle()


func _party() -> Party:
	return page.host.party_host.party


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)


func _to_phase(phase: Party.Phase) -> bool:
	for i in MOST_PICTURES:
		if _party().phase == phase:
			break
		page.host.picture(FRAME_MS)
	await settle()
	eq(_party().phase, phase, "phase")
	return _party().phase == phase


## From setup to a race that drives: past the card and the race's own count, with one short fast lap.
func _to_driving() -> bool:
	page.host.party_host.options.laps = 1
	page.host.party_host.options.car_speed = 5.0
	await _press(page.setup, "Start")
	if not await _to_phase(Party.Phase.GAME):
		return false
	_pictures(40)
	eq(page.host.party_host.race.session.countdown_left_s(), 0.0, "driving")
	return page.rally != null


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = down
	page.get_viewport().push_input(e)


func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = down
	page.get_viewport().push_input(e)


## What the player's car is told after one picture.
func _held() -> Steer.Kind:
	_pictures(1)
	var session := page.host.party_host.race.session
	return session._held[session.players[0].id]


func _places() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for car: Node3D in page.rally.world.cars.values():
		out.append(car.position)
	return out


func _saved_files() -> Array[String]:
	var out: Array[String] = []
	for path: String in [SAVE, SAVE + SavedJson.SECOND_SUFFIX]:
		if FileAccess.file_exists(path):
			out.append(FileAccess.get_file_as_string(path))
	return out


## Three games from the first race, through results and board to the end, the points checked after each.
func _play_three() -> bool:
	var total := 0
	for game in 3:
		if game > 0:
			check(page.card != null, "a card before game %d" % (game + 1))
			page.host.party_host.options.laps = 1
			if not await _to_phase(Party.Phase.GAME):
				return false
		var race := page.host.party_host.race
		eq(race.session.sim.cars.size(), 4, "one player and 3 computer cars")
		if not await _to_phase(Party.Phase.RESULTS):
			return false
		check(page.results_page != null, "results")
		# The last game counts double.
		var car := race.car_of(_party().players[0].number)
		total += POINTS[race.session.places().find(car)] * (2 if game == 2 else 1)
		eq(_party().players[0].points, total, "points after game %d" % (game + 1))
		await _press(page.results_page, "Next")
		# The moment's 8 s.
		_pictures(81)
		await settle()
		if game < 2:
			check(page.board != null, "board")
			# By its own name: the board's line "Next: Rally" is a node "Next" too.
			page.board.next.pressed.emit()
			await settle()
	return true


func test_play_here_opens_setup_with_one_player_and_no_server() -> void:
	await _title()
	if not await _play_here():
		return
	check(not page.title.is_visible_in_tree(), "title gone")
	check(not page.lobby.is_visible_in_tree(), "setup over the lobby")
	eq(page.host.server.port(), 0, "no server listens")
	eq(_party().players.size(), 1, "players")
	if _party().players.size() == 1:
		eq([_party().players[0].seat, _party().players[0].name, _party().players[0].here], [1, "Mia", true], "player")


func test_back_from_setup_and_the_lobby_is_the_title_and_hosting_still_works() -> void:
	await _title()
	if not await _play_here():
		return
	await _press(page.setup, "Back")
	check(page.setup == null and page.lobby != null and page.lobby.is_visible_in_tree(), "the lobby")
	await _press(page.lobby, "Back")
	check(page.host == null and page.lobby == null, "left")
	check(page.title.is_visible_in_tree(), "title")
	await _press(page.title, "Host")
	check(page.lobby != null, "a lobby")
	check(page.host != null and page.host.server.port() > 0, "a server listens")


func test_a_whole_party_of_three_games_to_the_end_and_nothing_saved() -> void:
	SavedJson.remove(SAVE)
	var there := FileAccess.open(SAVE, FileAccess.WRITE)
	there.store_string("a hosted party's save")
	there.close()
	await _title()
	if not await _play_here():
		return
	await _press(page.setup, "Short")
	eq(_party().length, 3, "games")
	if not await _to_driving() or not await _play_three():
		return
	check(page.ending != null, "end page")
	await _press(page.ending, "NewParty")
	check(page.setup == null and page.ending == null and page.lobby.is_visible_in_tree(), "New party is the lobby")
	eq(_party().players.size(), 1, "still the one player")
	await _press(page.lobby, "Back")
	check(page.title.is_visible_in_tree(), "title")
	eq(_saved_files(), ["a hosted party's save"] as Array[String], "the hosted party's save is as it was")
	SavedJson.remove(SAVE)


func test_play_again_and_end_party_write_no_save() -> void:
	SavedJson.remove(SAVE)
	await _title()
	if not await _play_here() or not await _to_driving():
		return
	await _press(page.rally, "PauseRace")
	await _press(page.pause, "End")
	await _press(page.pause, "Yes")
	check(page.ending != null and page.rally == null, "ended early")
	await _press(page.ending, "Again")
	check(page.goal != null, "Play again shows the goal")
	past_goal(page.host.party_host.party)
	_pictures(1)
	check(page.card != null, "and then the card")
	_pictures(1)
	eq(_saved_files(), [] as Array[String], "no save file")


func test_keys_and_a_finger_steer_and_the_corner_button_does_not() -> void:
	await _title()
	if not await _play_here() or not await _to_driving():
		return
	eq(_held(), Steer.Kind.NONE, "nothing held")
	_key(KEY_LEFT, true)
	eq(_held(), Steer.Kind.LEFT, "left arrow")
	_pictures(10)
	eq(_held(), Steer.Kind.LEFT, "held for longer than a phone's input lasts")
	_key(KEY_LEFT, false)
	eq(_held(), Steer.Kind.NONE, "let go")
	_touch(Vector2(SCREEN.x * 0.75, SCREEN.y * 0.75), true)
	eq(_held(), Steer.Kind.RIGHT, "a finger on the right half")
	_touch(Vector2(SCREEN.x * 0.75, SCREEN.y * 0.75), false)
	_touch(page.rally.corner.get_global_rect().get_center(), true)
	eq(_held(), Steer.Kind.NONE, "a finger on Pause")


## The half second a new page takes no press for is not for the steering.
func test_a_finger_put_down_in_the_first_half_second_of_a_race_steers() -> void:
	await _title()
	if not await _play_here():
		return
	await _press(page.setup, "Start")
	if not await _to_phase(Party.Phase.GAME):
		return
	_touch(Vector2(SCREEN.x * 0.75, SCREEN.y * 0.75), true)
	eq(_held(), Steer.Kind.RIGHT, "a finger in the race's first picture")


func test_pause_stands_the_race_still_and_counts_three_two_one() -> void:
	await _title()
	if not await _play_here() or not await _to_driving():
		return
	_key(KEY_RIGHT, true)
	page.go_back()
	_pictures(1)
	await settle()
	check(page.pause != null, "Back opens Pause")
	if page.pause == null:
		return
	var still := _places()
	_pictures(10)
	eq(_places(), still, "stands still")
	await _press(page.pause, "Keep")
	_pictures(1)
	eq(page.rally.count_line.text, "3", "the count")
	eq(_places(), still, "still in the count")
	eq(_held(), Steer.Kind.NONE, "a key held into Pause is let go")
	# 3 s of count: 35 pictures of 100 ms are past it.
	_pictures(35)
	check(_places() != still, "moving again")


## From setup: More, the named buttons, and back to setup.
func _choose(buttons: Array) -> void:
	await _press(page.setup, "More")
	for button: String in buttons:
		await _press(page.more, button)
	await _press(page.more, "Back")


## Starts and steps to the race; its laps, speed and help.
func _raced() -> Array:
	await _press(page.setup, "Start")
	if not await _to_phase(Party.Phase.GAME):
		return []
	var settings := page.host.party_host.race.session.sim.settings
	return [settings.laps, settings.speed, settings.help]


func _fresh_shell() -> bool:
	unmount()
	await _title(RaceFile.new(CHOICES))
	return await _play_here()


func test_mores_choices_reach_the_race_alone_and_are_found_again() -> void:
	SavedJson.remove(CHOICES)
	await _title(RaceFile.new(CHOICES))
	if not await _play_here():
		return
	await _choose(PICKS)
	eq(await _raced(), [10, 2.25, SteeringHelp.Help.OFF], "picked")
	if not await _fresh_shell():
		return
	eq(await _raced(), [10, 2.25, SteeringHelp.Help.OFF], "a new shell finds them")
	if not await _fresh_shell():
		return
	await _choose(["Normal"])
	# The defaults: 5 laps, speed 2, help Light.
	eq(await _raced(), [5, 2.0, SteeringHelp.Help.LIGHT], "Back to normal")
	SavedJson.remove(CHOICES)
