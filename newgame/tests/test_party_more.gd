## More, off setup: the race's own rows in the race's own file, the two puzzle choices only when playing alone, "Back to
## normal" for what is shown and nothing else; read at four screens and worked with a remote, a finger or a mouse.
extends "res://tests/join_net_case.gd"

const Readability := preload("res://tests/readability.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const More := preload("res://scripts/party/screens/more_page.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Party := preload("res://scripts/party/party.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const Options := preload("res://scripts/race/race_options.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")

const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
var PATH := run_path("party_more_setup.json")
## The least height a finger hits.
const FINGER_PX := 48.0

var more: More
var race: FakeRaceFile
var _backs := 0
var _default_path := ""
var _page: Page


func unmount() -> void:
	more = null
	_page = null
	super()
	SavedJson.remove(PATH)
	if _default_path != "":
		SetupFile.default_path = _default_path
		_default_path = ""


func _setup_file() -> SetupFile:
	var file := SetupFile.new()
	file.path = PATH
	return file


## The page alone on the paper. content is what the race's file holds.
func _more(alone: bool, content := "", screen: Array = SCREENS[1], keep_setup := false) -> More:
	if not keep_setup:
		SavedJson.remove(PATH)
	race = FakeRaceFile.new(content)
	var root := Control.new()
	var paper := Parts.paper()
	paper.size = Vector2(screen[0])
	root.add_child(paper)
	more = More.new()
	more.alone = alone
	more.race_file = race
	more.setup_file = _setup_file()
	root.add_child(more)
	_backs = 0
	more.back_chosen.connect(func() -> void: _backs += 1)
	await mount(root, screen[0])
	more.lay_out(screen[1])
	more.show_page()
	await settle()
	return more


func _button(name: String) -> Button:
	var found := more.find_child(name, true, false) as Button
	if found == null or not found.is_visible_in_tree():
		check(false, "no button " + name)
		return null
	return found


func _press(name: String) -> void:
	var b := _button(name)
	if b != null:
		await _click(more, b.get_global_rect().get_center())


func _texts() -> Array[String]:
	var out: Array[String] = []
	for node: Node in more.find_children("*", "Control", true, false):
		if (node is Label or node is Button) and (node as Control).is_visible_in_tree():
			out.append(str(node.get("text")))
	out.sort()
	return out


## The names of the buttons marked as chosen, by their thicker edge.
func _marked() -> Array[String]:
	var out: Array[String] = []
	for node: Node in more.find_children("*", "Button", true, false):
		var b := node as Button
		if not b.is_visible_in_tree():
			continue
		var box := b.get_theme_stylebox("normal") as StyleBoxFlat
		if box.bg_color == Parts.CHOSEN_FILL:
			out.append(str(b.name))
	out.sort()
	return out


func _speed() -> String:
	var label := more.find_child("car_speed_value", true, false) as Label
	return label.text if label != null else "(none)"


func _saved() -> Options:
	return Sliders.load_from(race)


func _focused(page: Control) -> String:
	var held := page.get_viewport().gui_get_focus_owner()
	return str(held.name) if held != null else "(none)"


func _key(page: Control, code: Key) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func _click(page: Control, at: Vector2) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func test_a_party_has_the_three_race_rows_and_only_the_approved_words() -> void:
	await _more(false)
	var want: Array[String] = ["+", "-", "10", "2", "3", "5", "7", "Back", "Back to normal", "Car speed", "Laps",
			"Light", "More", "Off", "Steering help", "Strong"]
	eq(_texts(), want, "words")


func test_playing_alone_adds_the_two_puzzle_rows() -> void:
	await _more(true)
	var want: Array[String] = ["+", "-", "10", "1:30", "2", "2:00", "3", "3:00", "5", "7", "Back", "Back to normal",
			"Car speed", "Easy", "Hard", "Laps", "Light", "Mixed", "More", "Off", "Puzzle time", "Puzzles",
			"Steering help", "Strong"]
	eq(_texts(), want, "words")


func test_the_page_shows_what_the_races_file_holds() -> void:
	await _more(false, '{"laps":7,"help":0,"car_speed":3.25}')
	# Laps 3, 5, 7, 10: 7 is the third. Help Off, Light, Strong: 0 is the first.
	eq(_marked(), ["help_0", "laps_2"] as Array[String], "marked")
	eq(_speed(), "3.25", "speed")


func test_no_file_and_a_broken_one_mean_the_defaults() -> void:
	for content: String in ["", "{", "[1]", '{"laps":4,"help":9,"car_speed":"fast"}']:
		var out := FileAccess.open(PATH, FileAccess.WRITE)
		out.store_string("{")
		out.close()
		await _more(true, content, SCREENS[1], true)
		# 5 laps, help Light, Mixed puzzles, 2:00.
		eq(_marked(), ["help_1", "laps_1", "puzzles_1", "time_1"] as Array[String], "marked for " + content)
		eq(_speed(), "2", "speed for " + content)
		unmount()


func test_a_press_saves_to_the_races_file_and_keeps_the_rest() -> void:
	await _more(false, '{"car_size":0.7}')
	await _press("laps_3")
	await _press("help_2")
	await _press("car_speed_plus")
	eq(_saved().laps, 10, "laps")
	eq(_saved().help, SteeringHelp.Help.STRONG, "help")
	eq(_saved().car_speed, 2.25, "one step up")
	eq(_saved().car_size, 0.7, "not on this page")
	await _press("car_speed_minus")
	await _press("car_speed_minus")
	eq(_saved().car_speed, 1.75, "two steps down")
	eq(_speed(), "1.75", "shown")
	eq(_marked(), ["help_2", "laps_3"] as Array[String], "marked")


func test_the_speed_stops_at_its_ends_and_the_focus_stays() -> void:
	for spec: Array in [[1.0, "car_speed_minus", "car_speed_plus", "1"], [5.0, "car_speed_plus", "car_speed_minus", "5"]]:
		await _more(false, '{"car_speed":%s}' % spec[0])
		var end := _button(spec[1])
		var other := _button(spec[2])
		if end == null or other == null:
			return
		check(end.disabled, "greyed at " + spec[3])
		check(not other.disabled, "the other way at " + spec[3])
		end.grab_focus()
		await _key(more, KEY_ENTER)
		eq(_speed(), spec[3], "stays at " + spec[3])
		eq(_focused(more), spec[1], "focus stays")
		unmount()


func test_the_puzzle_choices_are_held_for_the_next_shape_race() -> void:
	await _more(true)
	_setup_file().set_length(7)
	await _press("puzzles_2")
	await _press("time_0")
	eq(_setup_file().puzzles(), "hard", "puzzles")
	eq(_setup_file().puzzle_time_s(), 90, "time in seconds")
	eq(_setup_file().length(), 7, "the length is kept")
	await _press("puzzles_0")
	await _press("time_2")
	eq(_setup_file().puzzles(), "easy", "puzzles")
	eq(_setup_file().puzzle_time_s(), 180, "time in seconds")


func test_the_puzzle_file_means_the_defaults_when_wrong_and_takes_only_offered_values() -> void:
	SavedJson.remove(PATH)
	var file := _setup_file()
	for text: String in ["", "{", '{"version":1,"puzzles":"huge","puzzle_time_s":91}',
			'{"version":1,"puzzles":2,"puzzle_time_s":"90"}', '{"version":2,"puzzles":"hard","puzzle_time_s":90}']:
		var out := FileAccess.open(PATH, FileAccess.WRITE)
		out.store_string(text)
		out.close()
		eq(file.puzzles(), "mixed", "puzzles for " + text)
		eq(file.puzzle_time_s(), 120, "time for " + text)
	eq(file.set_puzzles("huge"), ERR_INVALID_PARAMETER, "not offered")
	eq(file.set_puzzle_time_s(91), ERR_INVALID_PARAMETER, "not offered")


func test_back_to_normal_resets_what_is_shown_and_nothing_else() -> void:
	for alone: bool in [false, true]:
		SavedJson.remove(PATH)
		var file := _setup_file()
		file.set_length(3)
		file.set_puzzles("hard")
		file.set_puzzle_time_s(180)
		await _more(alone, '{"laps":10,"help":2,"car_speed":4,"car_size":0.7}', SCREENS[1], true)
		await _press("Normal")
		eq(_saved().laps, 5, "laps")
		eq(_saved().help, SteeringHelp.Help.LIGHT, "help")
		eq(_saved().car_speed, 2.0, "speed")
		eq(_saved().car_size, 0.7, "car size is not on this page")
		eq(_setup_file().length(), 3, "the length is not on this page")
		eq(_setup_file().puzzles(), "mixed" if alone else "hard", "puzzles, alone %s" % alone)
		eq(_setup_file().puzzle_time_s(), 120 if alone else 180, "time, alone %s" % alone)
		eq(_speed(), "2", "shown")
		unmount()


func test_back_tells_and_the_focus_opens_on_the_first_rows_choice() -> void:
	await _more(false, '{"laps":7}')
	eq(_focused(more), "laps_2", "party")
	await _press("Back")
	eq(_backs, 1, "back")
	unmount()
	await _more(true)
	eq(_focused(more), "puzzles_1", "alone")


func test_a_remote_walks_a_partys_rows() -> void:
	await _more(false)
	for step: Array in [[KEY_LEFT, "laps_0"], [KEY_LEFT, "laps_0"], [KEY_UP, "Back"], [KEY_DOWN, "laps_0"],
			[KEY_DOWN, "help_0"], [KEY_RIGHT, "help_1"], [KEY_DOWN, "car_speed_plus"],
			[KEY_LEFT, "car_speed_minus"], [KEY_DOWN, "Normal"], [KEY_UP, "car_speed_minus"]]:
		await _key(more, step[0])
		eq(_focused(more), step[1], "after key %d" % step[0])
	eq(_saved().laps, 5, "moving chooses nothing")
	eq(_saved().help, SteeringHelp.Help.LIGHT, "moving chooses nothing")


func test_a_remote_crosses_between_the_two_columns_playing_alone() -> void:
	await _more(true)
	for step: Array in [[KEY_RIGHT, "puzzles_2"], [KEY_RIGHT, "laps_0"], [KEY_LEFT, "puzzles_2"],
			[KEY_DOWN, "time_2"], [KEY_DOWN, "Normal"], [KEY_UP, "time_0"], [KEY_UP, "puzzles_0"], [KEY_UP, "Back"],
			[KEY_DOWN, "puzzles_0"]]:
		await _key(more, step[0])
		eq(_focused(more), step[1], "after key %d" % step[0])


func test_a_hidden_page_is_not_refreshed_and_only_changes_are_written() -> void:
	await _more(true)
	var written := more.writes
	check(written > 0, "the first values are written")
	var refreshed := more.refreshes
	more.refresh()
	eq(more.refreshes, refreshed + 1, "shown: refreshed")
	eq(more.writes, written, "nothing changed")
	race.text = '{"laps":10}'
	more.refresh()
	eq(more.writes, written + 1, "one row changed")
	more.visible = false
	more.refresh()
	eq(more.refreshes, refreshed + 2, "hidden: left alone")
	more.visible = true
	eq(more.refreshes, refreshed + 3, "refreshed when shown again")


func test_the_page_reads_and_fits_at_four_screens() -> void:
	for screen: Array in SCREENS:
		for alone: bool in [false, true]:
			# The speed at its end, so a greyed button is read too.
			await _more(alone, '{"car_speed":5}', screen)
			var size: Vector2i = screen[0]
			var at := "at %s, alone %s" % [size, alone]
			var r: Dictionary = Readability.check(more.get_parent(), Vector2(size))
			eq(r.faults, [] as Array[String], "readability " + at)
			# Title, Back, Back to normal, three rows of 5, 4 and 4 texts; alone two rows of 4 more.
			eq(r.seen, 24 if alone else 16, "texts seen " + at)
			_check_boxes(screen[1], at)
			unmount()


## Inside the safe area, apart, and every button high enough for a finger.
func _check_boxes(safe: Rect2, at: String) -> void:
	var boxes: Array[Control] = []
	for node: Node in more.find_children("*", "Control", true, false):
		if (node is Label or node is Button) and (node as Control).is_visible_in_tree():
			boxes.append(node as Control)
	for i in boxes.size():
		var box := boxes[i].get_global_rect()
		check(safe.grow(0.5).encloses(box), "%s %s outside the safe area %s" % [boxes[i].name, box, at])
		if boxes[i] is Button:
			check(box.size.y >= FINGER_PX - 0.5, "%s %s low for a finger %s" % [boxes[i].name, box.size, at])
		for j in i:
			check(not box.intersects(boxes[j].get_global_rect()),
					"%s overlaps %s %s" % [boxes[i].name, boxes[j].name, at])


## The shell on a big screen with one player in, on setup.
func _shell() -> Page:
	_default_path = SetupFile.default_path
	SetupFile.default_path = PATH
	_page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	_page.kind = Page.Kind.BIG
	_page.race_file = FakeRaceFile.new()
	await mount(_page, Vector2i(844, 390))
	_page.title.main.pressed.emit()
	await settle()
	_page.host.set_process(false)
	_page.host.party_host.party.join(1, 1)
	_page.lobby.refresh()
	_named("Start").pressed.emit()
	await settle()
	return _page


func _named(name: String) -> Button:
	var on: Control = _page.lobby
	if _page.more != null:
		on = _page.more
	elif _page.setup != null:
		on = _page.setup
	return on.find_child(name, true, false) as Button


func test_setups_more_opens_the_page_and_back_is_one_step() -> void:
	await _shell()
	for way: String in ["button", "remote"]:
		_named("More").pressed.emit()
		await settle()
		if _page.more == null:
			check(false, "no More page")
			return
		check(not _page.setup.is_visible_in_tree(), "setup hidden")
		check(not _page.more.alone, "a party, not alone")
		var before := _page.setup.refreshes
		_page.host.picture(PICTURE_MS)
		eq(_page.setup.refreshes, before, "the hidden setup is left alone")
		if way == "button":
			_named("Back").pressed.emit()
		else:
			check(_page.go_back(), "a step to go back")
		await settle()
		eq(_page.more, null, "closed by " + way)
		check(_page.setup != null and _page.setup.is_visible_in_tree(), "setup after " + way)
		eq(_focused(_page), "More", "focus after " + way)


func test_a_start_by_a_phone_closes_more_and_setup() -> void:
	await _shell()
	_named("More").pressed.emit()
	await settle()
	if _page.more == null:
		check(false, "no More page")
		return
	_page.host.party_host.party.start()
	past_goal(_page.host.party_host.party)
	_page.host.picture(PICTURE_MS)
	await settle()
	eq(_page.more, null, "More closed")
	eq(_page.setup, null, "setup closed")
	check(_page.card != null and _page.card.is_visible_in_tree(), "the card of the first game")
	check(not _page.lobby.is_visible_in_tree(), "no lobby under it")


func test_one_press_never_works_two_pages() -> void:
	for way: String in ["key", "mouse"]:
		await _shell()
		var party: Party = _page.host.party_host.party
		for name: String in ["More", "Back"]:
			var b := _named(name)
			if way == "key":
				b.grab_focus()
				await _key(_page, KEY_ENTER)
			else:
				await _click(_page, b.get_global_rect().get_center())
			eq(_page.more != null, name == "More", "%s by %s" % [name, way])
			check(_page.setup != null, "setup still there after %s by %s" % [name, way])
		eq(party.phase, Party.Phase.LOBBY, "nothing started by " + way)
		eq(party.length, 5, "no card pressed by " + way)
		unmount()
