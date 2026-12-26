## Shape Race turned on for phones: which big screen offers it, More's "Games" at Start, a saved party that goes on,
## and a whole party of Rally, Shape Race, Rally over the real link with phones that play.
extends "res://tests/party_link_case.gd"

const Kinds := preload("res://scripts/party/party_kinds.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const Alone := preload("res://scripts/party/party_alone.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const Robot := preload("res://tests/party_shape_robot.gd")
const Match := preload("res://scripts/shape/shape_match.gd")

const RALLY := Result.Game.RALLY
const SHAPE := Result.Game.SHAPE_RACE
const MOST_WAITS := 600
## 0.5 s of pictures, in which a new page takes no tap, and a picture more.
const FRESH_PICTURES := 6

## The port the next host listens on; 0 takes any.
var _port := 0


func start() -> void:
	server = HostServer.new()
	eq(server.start(LOOPBACK, _port), OK, "host started")


func test_only_a_big_screen_of_1280_by_720_offers_shape_race() -> void:
	for case: Array in [[Vector2i(1920, 1080), false, [RALLY, SHAPE, RALLY]],
			[Vector2i(1280, 720), false, [RALLY, SHAPE, RALLY]], [Vector2i(1279, 720), false, [RALLY, RALLY, RALLY]],
			[Vector2i(1280, 719), false, [RALLY, RALLY, RALLY]], [Vector2i(1920, 1080), true, [RALLY, RALLY, RALLY]]]:
		_open(case[0], case[1], 2)
		check(screen(Asks.What.START), "started")
		var want: Array[int] = []
		want.assign(case[2])
		eq(hosting.party.kinds, want, "%s, phone %s" % [case[0], case[1]])
		_close()


func test_mores_games_counts_at_the_next_start() -> void:
	for case: Array in [["shape", [SHAPE, SHAPE, SHAPE]], ["rally", [RALLY, RALLY, RALLY]],
			["both", [RALLY, SHAPE, RALLY]]]:
		_open(Vector2i(1920, 1080), false, 2)
		# As More does in the lobby: it writes its file and tells the host nothing.
		SetupFile.new().set_game_choice(case[0])
		tap(phones[0], "ready")
		tap(phones[1], "ready")
		tap(phones[0], "start")
		var want: Array[int] = []
		want.assign(case[1])
		eq(hosting.party.kinds, want, "games " + str(case[0]))
		_close()


func test_mores_games_counts_when_playing_alone_too() -> void:
	for case: Array in [["shape", [SHAPE, SHAPE, SHAPE, SHAPE, SHAPE]], ["rally", [RALLY, RALLY, RALLY, RALLY, RALLY]]]:
		start()
		var alone := Alone.new(server, RandomNumberGenerator.new())
		tree.root.add_child(alone)
		SetupFile.new().set_game_choice(case[0])
		alone.open_alone("Mia")
		check(alone.ask(Asks.What.START, alone.party.turn), "started")
		var want: Array[int] = []
		want.assign(case[1])
		eq(alone.party.kinds, want, "games " + str(case[0]))
		tree.root.remove_child(alone)
		alone.free()
		server.close()
		server.free()
		server = null


func test_a_saved_party_with_shape_race_is_offered_again_and_goes_on() -> void:
	SetupFile.new().set_length(3)
	_open(Vector2i(1920, 1080), false, 2)
	check(screen(Asks.What.START), "started")
	past_goal(hosting.party)
	check(screen(Asks.What.SKIP), "the first Rally skipped")
	eq(hosting.party.phase, Party.Phase.BOARD, "before Shape Race")
	# The next host listens where the last did: a phone's secret is for one address and port.
	_port = server.port()
	drop_host()
	mount_host()
	_big(Vector2i(1920, 1080), false)
	check(hosting.has_saved(), "offered again")
	check(hosting.go_on_saved(), "goes on")
	for i in MOST_WAITS:
		if hosting.party.players.all(func(player: Variant) -> bool: return player.here):
			break
		picture()
	settle()
	eq(hosting.party.kind(), SHAPE, "with Shape Race")
	check(screen(Asks.What.NEXT), "to picking sides")
	_all_ready()
	var of_match := _to_match()
	check(of_match != null, "and it plays")


func test_a_small_screen_does_not_offer_a_saved_party_with_shape_race() -> void:
	_open(Vector2i(1920, 1080), false, 2)
	check(screen(Asks.What.START), "started")
	drop_host()
	phones.clear()
	mount_host()
	_big(Vector2i(800, 480), false)
	eq(hosting.has_saved(), false, "not offered")


func test_rally_shape_race_rally_with_2_phones() -> void:
	_whole_party(["Ann", "Ben"])


func test_rally_shape_race_rally_with_3_phones() -> void:
	_whole_party(["Ann", "Ben", "Cid"])


func test_rally_shape_race_rally_with_4_phones() -> void:
	_whole_party(["Ann", "Ben", "Cid", "Dot"])


func test_one_team_reaches_the_party_and_nobody_picks_a_side() -> void:
	_open(Vector2i(1920, 1080), false, 2)
	# As More does: it writes its file and tells the host nothing.
	SetupFile.new().set_game_choice("shape")
	SetupFile.new().set_one_team(true)
	SetupFile.new().set_puzzle_time_s(SetupFile.PUZZLE_TIMES_S[0])
	check(screen(Asks.What.START), "started")
	past_goal(hosting.party)
	eq(hosting.party.phase, Party.Phase.CARD, "no page to pick a side")
	var of_match := _to_match()
	if of_match != null:
		eq(of_match.boards.size(), 1, "one board for all")
		eq(of_match.limit_s, float(SetupFile.PUZZLE_TIMES_S[0]), "the time chosen in the same lobby")


func test_the_picture_is_picked_while_sides_are_picked_and_a_change_of_side_keeps_it() -> void:
	_open(Vector2i(1920, 1080), false, 3)
	SetupFile.new().set_game_choice("shape")
	check(screen(Asks.What.START), "started")
	while hosting.party.phase == Party.Phase.GOAL:
		picture()
	eq(hosting.party.phase, Party.Phase.TEAMS, "sides are picked")
	picture()
	var asked := hosting.shape.planned_puzzle()
	check(asked != "", "a picture is picked already")
	settle(FRESH_PICTURES)
	var before := hosting.party.sides.duplicate()
	var mover := before.find(0 if before.count(0) == 2 else 1)
	tap(phones[mover], "pick_%d" % (1 - before[mover]))
	picture()
	check(hosting.party.sides != before, "somebody changed sides")
	var now := hosting.party.sides.duplicate()
	eq(hosting.shape.planned_puzzle(), asked, "the same picture")
	eq(hosting.shape.plans_made, 1, "looked for once")
	_all_ready()
	var of_match := _to_match()
	if of_match == null:
		return
	for player in 3:
		eq(of_match.board_of(player), of_match.boards[now[player]], "player %d plays on the side picked" % (player + 1))


## A tablet as the big screen has rounded corners and a home bar.
func test_boards_shelves_and_words_keep_off_what_covers_the_screen() -> void:
	var free := Rect2(40, 24, 1200, 740)
	remove_save()
	mount_host()
	_big(Vector2i(1280, 800), false)
	hosting.safe_px = func() -> Rect2: return free
	hosting.open_party()
	hosting.set_length(3)
	SetupFile.new().set_game_choice("shape")
	for i in 2:
		join_phone(["Ann", "Ben"][i])
	settle()
	check(screen(Asks.What.START), "started")
	past_goal(hosting.party)
	_all_ready()
	if _to_match() == null:
		return
	var layout := hosting.shape.layout
	var parts: Array[Rect2] = [layout.clock]
	parts.append_array(layout.boards)
	parts.append_array(layout.shelves)
	parts.append_array(layout.words)
	for part in parts:
		check(free.grow(0.5).encloses(part), "%s in %s" % [part, free])
	_close()


func _close() -> void:
	unmount()
	phones.clear()
	clients.clear()
	hosting = null
	server = null


func _big(px: Vector2i, phone: bool) -> void:
	hosting.screen_px = func() -> Vector2i: return px
	hosting.is_phone = func() -> bool: return phone


func _open(px: Vector2i, phone: bool, count: int) -> void:
	remove_save()
	mount_host()
	_big(px, phone)
	hosting.open_party()
	hosting.set_length(3)
	for i in count:
		join_phone(["Ann", "Ben", "Cid", "Dot"][i])
	settle()


# From the card, past the search and the count; null when it got nowhere.
func _to_match() -> Match:
	check(pictures_to(Party.Phase.GAME), "in the game")
	for i in MOST_WAITS:
		var game := hosting.shape
		if game != null and game.game_match != null and game.count_left_ms == 0:
			return game.game_match
		picture()
	check(false, "the match is playing")
	return null


# From a game's results past its moment to the board or the end, and off the board to the next card.
func _on_from_results(to: Party.Phase) -> void:
	check(screen(Asks.What.NEXT), "Next at the results")
	check(pictures_to(to), "past the moment")
	if to == Party.Phase.BOARD:
		check(screen(Asks.What.NEXT), "Next at the board")


# The page is up long enough to take a tap.
func _all_ready() -> void:
	settle(FRESH_PICTURES)
	for phone in phones:
		tap(phone, "ready")
	picture()


# The sides are as dealt; a player of side 0 builds the Shape Race's picture, so that side gets 3 stars, the other 1.
func _whole_party(names: Array[String]) -> void:
	SetupFile.new().set_puzzles("easy")
	_open(Vector2i(1920, 1080), false, names.size())
	check(screen(Asks.What.START), "started")
	past_goal(hosting.party)
	eq(hosting.party.kinds, [RALLY, SHAPE, RALLY] as Array[int], "the list")
	check(pictures_to(Party.Phase.RESULTS), "the first Rally ends")
	_on_from_results(Party.Phase.BOARD)
	eq(hosting.party.phase, Party.Phase.TEAMS, "sides are picked first")
	var sides := hosting.party.sides.duplicate()
	eq(sides.size(), names.size(), "everybody stands somewhere")
	_all_ready()
	var of_match := _to_match()
	if of_match == null:
		return
	eq(phones[0].party().kind, "shape", "the phones hear of it")
	var builder := sides.find(0)
	check(Robot.new(phones[builder], picture).build(of_match, builder), "Left builds its picture")
	eq(hosting.party.phase, Party.Phase.GAME, "the picture comes to life first")
	check(pictures_to(Party.Phase.RESULTS), "results")
	var want: Dictionary[int, int] = {}
	for i in sides.size():
		want[i + 1] = 3 if sides[i] == 0 else 1
	eq(hosting.party.gains, want, "stars")
	eq(hosting.party.player(1).entries[-1].puzzle, of_match.boards[0].puzzle.id, "the statue on the tower")
	_on_from_results(Party.Phase.BOARD)
	check(pictures_to(Party.Phase.RESULTS), "the last Rally ends")
	_on_from_results(Party.Phase.END)
	eq(hosting.party.games_played, 3, "all played")
