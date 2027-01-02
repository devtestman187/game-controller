## More's switch "One team": off at first, shown only where Shape Race can come up (not with "Games" on Rally), kept after
## a restart, worked by finger and arrow keys, and read at every size. A party with phones has it with the shape rows;
## playing alone never has it.
extends "res://tests/more_case.gd"

const Readability := preload("res://tests/readability.gd")


func _switch_shown() -> bool:
	var found := more.find_child("OneTeam", true, false) as Button
	return found != null and found.is_visible_in_tree()


func test_no_file_and_an_older_one_mean_no_one_team() -> void:
	SavedJson.remove(PATH)
	var file := _setup_file()
	for text: String in ["", "{", '{"version":1,"length":3,"puzzles":"hard"}', '{"version":1,"one_team":"yes"}',
			'{"version":1,"one_team":1}']:
		var out := FileAccess.open(PATH, FileAccess.WRITE)
		out.store_string(text)
		out.close()
		eq(file.one_team(), false, "one team for " + text)


func test_one_team_is_read_back_by_another_reader() -> void:
	var file := _setup_file()
	SavedJson.remove(PATH)
	file.set_length(7)
	for on: bool in [true, false, true]:
		eq(file.set_one_team(on), OK, "written")
		eq(_setup_file().one_team(), on, "read")
	eq(_setup_file().length(), 7, "the length is kept")


func test_only_a_party_with_phones_has_the_switch() -> void:
	as_made = true
	await _more(false)
	eq(_switch_shown(), true, "a party with phones, as the page is made")
	unmount()
	await _more(true)
	eq(_switch_shown(), false, "playing alone: nobody to be a team with")
	unmount()
	await _more(false)
	eq(_switch_shown(), false, "a page without the shape rows")


func test_the_switch_is_off_at_first_and_a_finger_turns_it_on_and_off() -> void:
	phone_rows = true
	await _more(false)
	eq(_marked().has("OneTeam"), false, "off at first")
	await _press("OneTeam")
	eq(_setup_file().one_team(), true, "on")
	eq(_marked().has("OneTeam"), true, "marked")
	await _press("OneTeam")
	eq(_setup_file().one_team(), false, "off")
	eq(_marked().has("OneTeam"), false, "unmarked")


func test_the_knob_stands_left_when_off_and_right_when_on() -> void:
	phone_rows = true
	await _more(false)
	var button := _button("OneTeam")
	if button == null:
		return
	var drawn := button.get_node("Track")
	var off: Vector2 = drawn.call("knob_center")
	await _press("OneTeam")
	var on: Vector2 = drawn.call("knob_center")
	check(on.x > off.x, "right of where it stood: %s, then %s" % [off, on])
	check(Rect2(Vector2.ZERO, button.size).has_point(on), "inside the button")
	# The words end before the track begins.
	var words := button.get_theme_font("font").get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			button.get_theme_font_size("font_size"))
	var track: Rect2 = drawn.call("track_rect")
	check(button.get_theme_stylebox("normal").get_margin(SIDE_LEFT) + words.x < track.position.x,
			"words to %s, track at %s" % [words.x, track.position.x])


func test_it_is_on_after_a_restart() -> void:
	_setup_file().set_one_team(true)
	phone_rows = true
	await _more(false, "", SCREENS[PHONE], true)
	eq(_marked().has("OneTeam"), true, "marked")


func test_the_switch_shows_only_where_shape_race_can_come_up() -> void:
	phone_rows = true
	await _more(false)
	for spec: Array in [["games_1", false], ["games_2", true], ["games_1", false], ["games_0", true]]:
		await _press(spec[0])
		eq(_switch_shown(), spec[1], "after " + str(spec[0]))


func test_back_to_normal_turns_it_off_only_where_it_is_shown() -> void:
	for shown: bool in [false, true]:
		SavedJson.remove(PATH)
		_setup_file().set_one_team(true)
		phone_rows = shown
		await _more(false, "", SCREENS[PHONE], true)
		await _press("Normal")
		eq(_setup_file().one_team(), not shown, "one team, shown %s" % shown)
		unmount()
	_setup_file().set_one_team(true)
	await _more(true, "", SCREENS[PHONE], true)
	await _press("Normal")
	eq(_setup_file().one_team(), true, "playing alone keeps the party's choice")


func test_the_arrow_keys_reach_the_switch_beside_back_to_normal() -> void:
	phone_rows = true
	await _more(false)
	for step: Array in [[KEY_DOWN, "puzzles_0"], [KEY_DOWN, "time_0"], [KEY_DOWN, "drift_0"], [KEY_DOWN, "Normal"], [KEY_RIGHT, "OneTeam"],
			[KEY_UP, "bump_strength_minus"], [KEY_DOWN, "OneTeam"], [KEY_DOWN, "OneTeam"], [KEY_RIGHT, "OneTeam"],
			[KEY_LEFT, "Normal"], [KEY_RIGHT, "OneTeam"]]:
		await _key(more, step[0])
		eq(_focused(more), step[1], "after key %d" % step[0])
	await _key(more, KEY_ENTER)
	eq(_setup_file().one_team(), true, "OK turns it on")


func test_the_focus_walk_leaves_a_hidden_switch_out_and_takes_it_back() -> void:
	phone_rows = true
	await _more(false)
	await _press("games_1")
	_button("games_1").grab_focus()
	for step: Array in [[KEY_DOWN, "puzzles_1"], [KEY_DOWN, "time_1"], [KEY_DOWN, "drift_1"], [KEY_DOWN, "Normal"]]:
		await _key(more, step[0])
		eq(_focused(more), step[1], "after key %d" % step[0])
	await _key(more, KEY_RIGHT)
	check(_focused(more) != "OneTeam", "not on the hidden switch, on " + _focused(more))
	await _press("games_0")
	_button("Normal").grab_focus()
	await _key(more, KEY_RIGHT)
	eq(_focused(more), "OneTeam", "back in the walk")


func test_the_switch_reads_and_fits_at_every_screen() -> void:
	for screen: Array in SCREENS:
		for on: bool in [false, true]:
			SavedJson.remove(PATH)
			_setup_file().set_one_team(on)
			phone_rows = true
			await _more(false, "", screen, true)
			var size: Vector2i = screen[0]
			var at := "at %s, on %s" % [size, on]
			var r: Dictionary = Readability.check(more.get_parent(), Vector2(size))
			eq(r.faults, [] as Array[String], "readability " + at)
			_check_boxes(screen[1], at)
			unmount()
