## More's rows for the two games: "Games" and the puzzle rows. Playing alone always, and in a party with phones.
## Kept after a restart, worked by finger and arrow keys, and read at every size.
extends "res://tests/more_case.gd"

const Readability := preload("res://tests/readability.gd")


func _file_text(text: String) -> void:
	var out := FileAccess.open(PATH, FileAccess.WRITE)
	out.store_string(text)
	out.close()


func test_no_file_and_an_older_one_mean_both_games() -> void:
	SavedJson.remove(PATH)
	var file := _setup_file()
	for text: String in ["", "{", '{"version":1,"length":3,"puzzles":"hard"}', '{"version":1,"games":"cat"}',
			'{"version":1,"games":2}']:
		_file_text(text)
		eq(file.game_choice(), "both", "games for " + text)


func test_the_games_choice_is_read_back_by_another_reader() -> void:
	var file := _setup_file()
	SavedJson.remove(PATH)
	file.set_length(7)
	for games: String in ["rally", "shape", "both"]:
		eq(file.set_game_choice(games), OK, "written")
		eq(_setup_file().game_choice(), games, "read")
	eq(_setup_file().length(), 7, "the length is kept")
	eq(file.set_game_choice("cat"), ERR_INVALID_PARAMETER, "not offered")
	eq(_setup_file().game_choice(), "both", "the last one stays")


func test_a_party_with_phones_has_the_shape_rows_as_the_page_is_made() -> void:
	as_made = true
	await _more(false)
	for name: String in ["games_0", "puzzles_0", "time_0"]:
		var found := more.find_child(name, true, false) as Button
		check(found != null and found.is_visible_in_tree(), name + " shown")
	# The 35 of playing alone and the switch.
	eq(_texts().size(), 36, "the race's and the Shape Race's")


func test_a_party_with_phones_has_the_shape_rows_and_only_the_approved_words() -> void:
	phone_rows = true
	await _more(false)
	var want: Array[String] = ["+", "+", "-", "-", "1.5", "10", "1:30", "2", "2:00", "3", "3:00", "5", "7", "Back",
			"Both", "Bump strength", "Car speed", "Defaults", "Drift", "Easy", "Games","Hard", "Laps", "Light", "Mixed", "More", "New", "Off", "Old", "One team",
			"Puzzle time", "Puzzles", "Rally", "Shape Race", "Steering help", "Strong"]
	eq(_texts(), want, "words")
	eq(_marked(), ["drift_0", "games_0", "help_1", "laps_1", "puzzles_1", "time_1"] as Array[String], "start values")


func test_a_finger_picks_games_and_they_show_again_after_a_restart() -> void:
	phone_rows = true
	await _more(false)
	await _press("games_2")
	eq(_setup_file().game_choice(), "shape", "kept")
	eq(_marked().has("games_2"), true, "marked")
	unmount()
	phone_rows = true
	_setup_file().set_game_choice("shape")
	await _more(false, "", SCREENS[PHONE], true)
	eq(_marked().has("games_2"), true, "after a restart")


func test_defaults_resets_the_games_choice_only_where_it_is_shown() -> void:
	for shown: bool in [false, true]:
		SavedJson.remove(PATH)
		_setup_file().set_game_choice("shape")
		phone_rows = shown
		await _more(false, "", SCREENS[PHONE], true)
		await _press("Normal")
		eq(_setup_file().game_choice(), "both" if shown else "shape", "games, shown %s" % shown)
		unmount()


func test_the_arrow_keys_reach_games_and_pick_one() -> void:
	phone_rows = true
	await _more(false)
	eq(_focused(more), "games_0", "opens on the first row's choice")
	for step: Array in [[KEY_RIGHT, "games_1"], [KEY_RIGHT, "games_2"], [KEY_RIGHT, "laps_0"], [KEY_LEFT, "games_2"],
			[KEY_UP, "Back"], [KEY_DOWN, "games_0"], [KEY_RIGHT, "games_1"]]:
		await _key(more, step[0])
		eq(_focused(more), step[1], "after key %d" % step[0])
	await _key(more, KEY_ENTER)
	eq(_setup_file().game_choice(), "rally", "OK picks it")


## A word as long as "Shape Race" must not push its button out over the card's side room.
func test_every_choice_stays_inside_its_cards_side_room() -> void:
	for screen: Array in SCREENS:
		phone_rows = true
		await _more(false, "", screen)
		for name: String in ["Row_games", "Row_puzzles", "Row_help", "Row_laps"]:
			var row := more.find_child(name, true, false) as Control
			var card := row.get_global_rect()
			# The row keeps 3 % of its width free at each side.
			var inside := card.grow_individual(-card.size.x * 0.03, 0.0, -card.size.x * 0.03, 0.0).grow(0.5)
			for node: Node in row.find_children("*", "Button", true, false):
				var button := (node as Button).get_global_rect()
				check(button.position.x >= inside.position.x and button.end.x <= inside.end.x,
						"%s %s in %s at %s" % [node.name, button, inside, screen[0]])
		unmount()


func test_the_shape_rows_read_and_fit_at_every_screen() -> void:
	for screen: Array in SCREENS:
		for alone: bool in [false, true]:
			phone_rows = true
			await _more(alone, '{"car_speed":5}', screen)
			var size: Vector2i = screen[0]
			var at := "at %s, alone %s" % [size, alone]
			var r: Dictionary = Readability.check(more.get_parent(), Vector2(size))
			eq(r.faults, [] as Array[String], "readability " + at)
			# 20 as without the shape rows, Games' 4, the puzzle rows' 8 and, with phones, the switch.
			eq(r.seen, 35 if alone else 36, "texts seen " + at)
			_check_boxes(screen[1], at)
			unmount()
