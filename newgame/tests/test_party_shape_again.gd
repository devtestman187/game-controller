## Once it has looked through the puzzles for one picture, the Shape Race reads none of their files for the next: it picks
## in a picture in which a page changes.
extends "res://tests/party_shape_case.gd"


func _draw() -> int:
	return 5


func test_the_second_picture_is_picked_without_reading_a_file() -> void:
	make(2, [0, 1] as Array[int])
	game.ahead(players, _draw)
	var first := game.planned_puzzle()
	check(first != "", "a first picture")
	# With nothing to read there, a second look at the files would find no picture.
	game.loader.data_dir = "res://no_such_folder/"
	for player in players:
		player.entries.append(Entry.of(first, 1, false))
	game.ahead(players, _draw)
	check(game.planned_puzzle() != "", "a second picture")
	check(game.planned_puzzle() != first, "another one: %s" % first)


func test_what_asks_for_a_new_picture() -> void:
	make(2, [0, 1] as Array[int])
	var changes: Dictionary[String, Callable] = {
		"nothing": func() -> void: pass,
		"a side": func() -> void: game.stand(PackedInt32Array([1, 0]), false),
		"one team": func() -> void: game.stand(PackedInt32Array(), true),
		"a floor": func() -> void: players[1].entries.append(Entry.of("boat", 1, false)),
		"a player less": func() -> void: players.remove_at(0),
	}
	# The side alone changes nothing: the picture is the same for both.
	var want: Dictionary[String, int] = {"nothing": 0, "a side": 0, "one team": 1, "a floor": 1, "a player less": 1}
	game.ahead(players, _draw)
	for what: String in changes:
		var before := game.plans_made
		changes[what].call()
		game.ahead(players, _draw)
		game.ahead(players, _draw)
		eq(game.plans_made - before, want[what], "pictures picked after: " + what)
