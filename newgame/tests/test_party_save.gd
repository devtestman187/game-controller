## Saving a party and going on with it, by the plan's "Saving".
extends "res://tests/party_case.gd"

const Save := preload("res://scripts/party/party_save.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")

## The brief: a restored party's turn is the saved one plus this.
const TURN_JUMP := 1000
const HOUR_MS := 3600000


func _restore(data: Dictionary) -> Party:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var party := Save.from_data(data, rng)
	check(party != null, "the save is believed")
	return party


## Through JSON text, as a file gives it: every number comes back as a float.
func _reread(party: Party) -> Party:
	var read: Variant = JSON.parse_string(JSON.stringify(Save.to_data(party)))
	return _restore(read)


## Two players, three games, one played: players 1 and 2 have 3 and 2 points.
func _after_one_game() -> Party:
	var party := _at_card(2)
	_play(party)
	return party


func test_the_saved_fields_are_the_plans() -> void:
	var party := _after_one_game()
	var first := party.player(1)
	first.name = "Fox"
	first.secret_hash = "0123456789abcdef".repeat(4)
	first.look.color = 2
	first.look.hat = "party"
	party.player(2).name = "Moon"
	party.party_seed = 4321
	var want := {
		"seed": 4321,
		"length": 3,
		# Lobby 0, card 1, game 2, results 3.
		"turn": 3,
		# The list of games is written at Start, as long as the party.
		"kinds": [RALLY, RALLY, RALLY],
		"played": 1,
		"highest": 2,
		"players": [
			{
				"number": 1, "seat": 1, "name": "Fox",
				# Joined as color 0, so a bear; only color and hat are changed here.
				"parts": {"color": 2, "hat": "party", "animal": "bear", "face": "smile"},
				"points": 3, "secret_hash": "0123456789abcdef".repeat(4),
				# Player 1 won the one Rally played.
				"rewards": ["cup"],
				# First place in that Rally: three stars, no puzzle.
				"entries": ["-3"],
			},
			{
				"number": 2, "seat": 2, "name": "Moon",
				# The second to join gets the second color and its toy: the cat, no hat.
				"parts": {"color": 1, "hat": "none", "animal": "cat", "face": "smile"},
				"points": 2, "secret_hash": "", "rewards": [], "entries": ["-2"],
			},
		],
	}
	eq(Save.to_data(party), want, "data")


func test_everything_saved_comes_back() -> void:
	var party := _after_one_game()
	var first := party.player(1)
	first.name = "Zoë"
	first.secret_hash = "f".repeat(64)
	first.look.color = 5
	first.look.hat = "tuft"
	var back := _reread(party)
	if back == null:
		return
	eq(back.length, 3, "length")
	eq(back.games_played, 1, "played")
	eq(back.highest_number, 2, "highest")
	eq(_numbers(back), [1, 2], "numbers")
	eq(_points(back), [3, 2], "points")
	eq(back.player(2).seat, 2, "seat")
	eq(back.player(1).name, "Zoë", "name")
	eq(back.player(1).secret_hash, "f".repeat(64), "hash")
	eq(back.player(1).look.color, 5, "color")
	eq(back.player(1).look.hat, "tuft", "hat")


## One game of a Rally or a Shape Race (by the party's turn of games), then on to the next card.
func _game(party: Party, places: Array[int], puzzle := "", finished := true) -> void:
	party.step(CARD_MS)
	var result := Result.new()
	result.kind = SHAPE if puzzle != "" else RALLY
	result.puzzle = puzzle
	result.places = places
	result.finished = finished
	check(party.game_done(result), "the result is taken")


func _to_next_card(party: Party) -> void:
	_ask(party, Party.SCREEN, Asks.What.NEXT)
	if party.phase == Party.Phase.REWARD:
		party.step(MOMENT_MS)
	if party.phase == Party.Phase.BOARD:
		_ask(party, Party.SCREEN, Asks.What.NEXT)


func _texts(player: Player) -> Array:
	return player.entries.map(func(entry: Save.Entry) -> String: return entry.text())


func test_every_entry_of_seven_games_comes_back() -> void:
	var party := _at_card(2, 7)
	_game(party, [1, 2])
	_to_next_card(party)
	_game(party, [1, 2], "lighthouse")
	_to_next_card(party)
	# The third game is skipped: no entry for anybody.
	party.skip()
	_to_next_card(party)
	_game(party, [1, 2], "castle", false)
	_to_next_card(party)
	_game(party, [2, 1])
	_to_next_card(party)
	_game(party, [1, 2], "boat")
	_to_next_card(party)
	# The seventh and last game counts twice.
	_game(party, [1, 2])
	var back := _reread(party)
	if back == null:
		return
	eq(_texts(back.player(1)), ["-3", "lighthouse3", "castle1", "-2", "boat3", "-3x"], "player 1")
	eq(_texts(back.player(2)), ["-2", "lighthouse3", "castle1", "-3", "boat3", "-2x"], "player 2")
	# 3 + 3 + 1 + 2 + 3 + 2x3 = 18 and 2 + 3 + 1 + 3 + 3 + 2x2 = 16.
	eq(_points(back), [18, 16], "points")


func test_a_save_right_after_the_start_has_no_entries() -> void:
	var back := _reread(_at_card(2, 7))
	if back == null:
		return
	eq(_texts(back.player(1)), [], "player 1")
	eq(_texts(back.player(2)), [], "player 2")


func test_a_save_of_version_2_is_not_offered() -> void:
	# In this run's own folder, as test_case_paths.gd asks of every party test.
	var folder := run_path("party_save_old_test")
	var path := folder.path_join("party.json")
	DirAccess.make_dir_recursive_absolute(folder)
	eq(SavedJson.write(path, 2, Save.to_data(_after_one_game())), OK, "an old save written")
	eq(SavedJson.read(path, Save.VERSION), {}, "not read at today's version")
	eq(SavedJson.remove(path), OK, "removed")


func test_kinds_keep_their_order() -> void:
	var party := _party(1, [SHAPE, RALLY])
	var back := _reread(party)
	if back != null:
		eq(back.kinds, party.kinds, "kinds")
		eq(back.kinds, [SHAPE, RALLY] as Array[int], "kinds as offered")


func test_the_turn_jumps_by_1000() -> void:
	var back := _reread(_after_one_game())
	if back != null:
		# Saved at turn 3.
		eq(back.turn, 3 + TURN_JUMP, "turn")


## The file is written when save_due fires. A restart that writes nothing would give the next restart the same turns.
func test_a_second_restart_never_hands_out_a_turn_again() -> void:
	var file: Array[Dictionary] = [Save.to_data(_after_one_game())]
	var back := _restore(file[0])
	var write := func() -> void: file[0] = Save.to_data(back)
	back.save_due.connect(write)
	back.resume()
	back.pause(Party.SCREEN)
	back.go_on()
	back.save_due.disconnect(write)
	# Saved at turn 3: restored 1003, paused 1004, on again 1005; the next restart must start above 1005.
	var again := _restore(file[0])
	check(again.turn > 1005, "turn after the second restart: got %d, want above 1005" % again.turn)


func test_everybody_is_away_unready_and_nothing_is_paused() -> void:
	var party := _after_one_game()
	party.set_ready(1, true)
	party.pause(1)
	var back := _reread(party)
	if back == null:
		return
	eq(back.players.map(func(p: Player) -> bool: return p.here), [false, false], "here")
	eq(back.players.map(func(p: Player) -> bool: return p.ready), [false, false], "ready")
	eq(back.paused, false, "paused")
	eq(back.paused_by, Party.NOBODY, "paused by")


func test_with_nobody_back_the_party_waits_forever() -> void:
	var back := _reread(_after_one_game())
	if back == null:
		return
	var turn := back.turn
	# Far past the 30 s that removes a lobby player, in small and large steps.
	back.step(AWAY_LIMIT_MS)
	back.step(HOUR_MS)
	eq(back.phase, Party.Phase.BOARD, "phase")
	eq(back.turn, turn, "turn")
	eq(_numbers(back), [1, 2], "players")
	eq(back.games_played, 1, "played")


func test_a_save_with_games_left_opens_the_board() -> void:
	var back := _reread(_after_one_game())
	if back != null:
		eq(back.phase, Party.Phase.BOARD, "after one game")
	# Saved at Start, before any game.
	var fresh_start := _reread(_at_card(1))
	if fresh_start != null:
		eq(fresh_start.phase, Party.Phase.BOARD, "with 0 games played")


func test_a_save_with_every_game_played_opens_the_end() -> void:
	var back := _reread(_at_end(2))
	if back != null:
		eq(back.phase, Party.Phase.END, "phase")


func test_a_new_player_in_the_next_lobby_gets_a_new_number() -> void:
	var party := _party(3)
	# Player 3 left the lobby before the start: 3 is used up all the same.
	party.set_here(3, false)
	party.step(AWAY_LIMIT_MS)
	_ask(party, Party.SCREEN, Asks.What.START)
	var back := _reread(party)
	if back == null:
		return
	back.set_here(1, true)
	_ask(back, Party.SCREEN, Asks.What.END)
	_ask(back, Party.SCREEN, Asks.What.FRESH)
	# The link gives the numbers; the party keeps the highest one, so that the save does.
	eq(back.highest_number, 3, "highest after the restore")
	var late := back.join(5, 4)
	eq(late.number if late != null else 0, 4, "number")
	eq(back.highest_number, 4, "highest")
