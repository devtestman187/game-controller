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
	check(screen(Asks.What.NEXT), "to its card")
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
	_whole_party(["Ann", "Ben"], [0, 1], [3, 1])


func test_rally_shape_race_rally_with_3_phones() -> void:
	_whole_party(["Ann", "Ben", "Cid"], [0, 1, 0], [3, 1, 3])


func test_rally_shape_race_rally_with_4_phones() -> void:
	_whole_party(["Ann", "Ben", "Cid", "Dot"], [0, 0, 1, 1], [3, 3, 1, 1])


# Between the cases of one test: everything gone, and nothing left to be freed a second time.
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


# `sides` by player, and the stars each gets from the Shape Race, which the first player of side 0 builds.
func _whole_party(names: Array[String], sides: Array[int], stars: Array[int]) -> void:
	SetupFile.new().set_puzzles("easy")
	_open(Vector2i(1920, 1080), false, names.size())
	check(screen(Asks.What.START), "started")
	past_goal(hosting.party)
	eq(hosting.party.kinds, [RALLY, SHAPE, RALLY] as Array[int], "the list")
	hosting.shape.sides = PackedInt32Array(sides)
	check(pictures_to(Party.Phase.RESULTS), "the first Rally ends")
	_on_from_results(Party.Phase.BOARD)
	var of_match := _to_match()
	if of_match == null:
		return
	eq(phones[0].party().kind, "shape", "the phones hear of it")
	var builder := sides.find(0)
	check(Robot.new(phones[builder], picture).build(of_match, builder), "Left builds its picture")
	eq(hosting.party.phase, Party.Phase.RESULTS, "results")
	var want: Dictionary[int, int] = {}
	for i in stars.size():
		want[i + 1] = stars[i]
	eq(hosting.party.gains, want, "stars")
	eq(hosting.party.player(1).entries[-1].puzzle, of_match.boards[0].puzzle.id, "the statue on the tower")
	_on_from_results(Party.Phase.BOARD)
	check(pictures_to(Party.Phase.RESULTS), "the last Rally ends")
	_on_from_results(Party.Phase.END)
	eq(hosting.party.games_played, 3, "all played")
