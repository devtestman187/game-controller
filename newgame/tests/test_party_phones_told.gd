## What each phone is told in every phase. Names on the wire are base64, worked out by hand:
## "Leo" is TGVv, "Ann" is QW5u, "Bo" is Qm8=.
extends "res://tests/party_phones_case.gd"

const Entry := preload("res://scripts/party/party_entry.gd")

const LEO := "TGVv"
const ANN := "QW5u"
const BO := "Qm8="


## Leo (1), Ann (2) and Bo (3), everybody ready, then the card.
func _trio() -> void:
	_room(3)
	phones.named(1, "Leo")
	phones.named(2, "Ann")
	phones.named(3, "Bo")
	for number: int in [1, 2, 3]:
		phones.asked(number, "ready", 0)


func _start() -> void:
	phones.asked(1, "start", party.turn)


## A whole Rally from the card: the places first to last, 0 a computer car.
func _race(places: Array[int], away: Array[int] = []) -> void:
	party.step(CARD_MS)
	var result := Result.new()
	result.places = places
	result.away = away
	party.game_done(result)


func _next() -> void:
	phones.asked(1, "next", party.turn)


## "Next" on a won game's results, then the moment watched to its end: the board or the end.
func _next_and_watch() -> void:
	_next()
	eq(party.phase, Party.Phase.REWARD, "the moment")
	party.step(MOMENT_MS)


func _fields(number: int) -> Dictionary:
	var told := _told(number)
	return {"turn": told.turn, "phase": told.phase, "paused": told.paused, "lead": told.lead, "ready": told.ready,
		"can_start": told.can_start, "game": told.game, "games": told.games, "kind": told.kind, "place": told.place,
		"points": told.points, "gain": told.gain, "who": told.who}


func _expect(number: int, want: Dictionary, when: String) -> void:
	var got := _fields(number)
	for field: String in want:
		eq(got[field], want[field], "%s, phone %d, %s" % [when, number, field])


func test_the_lobby() -> void:
	_trio()
	_tick()
	_expect(1, {"turn": 0, "phase": "lobby", "paused": false, "lead": true, "game": 0, "games": 3, "kind": "",
		"place": 0, "points": 0, "gain": 0, "who": ""}, "lobby")
	_expect(2, {"lead": false}, "lobby")
	eq(_told(1).type, Message.PARTY, "type")


func test_the_card_and_the_game() -> void:
	_trio()
	_start()
	_tick()
	_expect(2, {"turn": 1, "phase": "card", "paused": false, "lead": false, "game": 1, "games": 3, "kind": "rally",
		"place": 0, "points": 0, "gain": 0, "who": ""}, "card")
	party.step(CARD_MS)
	_tick()
	_expect(2, {"turn": 2, "phase": "game", "game": 1, "kind": "rally", "place": 0, "who": ""}, "game")


func test_the_results() -> void:
	_trio()
	_start()
	_race([2, 1, 3])
	_tick()
	# A Rally's points are 3, 2, 1.
	_expect(1, {"turn": 3, "phase": "results", "game": 1, "kind": "rally", "place": 2, "points": 2, "gain": 2,
		"who": ANN}, "results")
	_expect(2, {"place": 1, "points": 3, "gain": 3, "who": ANN}, "results")
	_expect(3, {"place": 3, "points": 1, "gain": 1, "who": ANN}, "results")


func test_a_computer_car_that_wins_has_no_name() -> void:
	_trio()
	_start()
	_race([0, 2, 1, 3])
	_tick()
	_expect(2, {"place": 2, "gain": 2, "who": ""}, "results")


func test_an_away_player_has_no_place_and_the_others_move_up() -> void:
	_trio()
	_start()
	_race([1, 2, 3], [1])
	_tick()
	_expect(1, {"place": 0, "gain": 1, "who": ANN}, "results")
	_expect(2, {"place": 1, "gain": 3}, "results")
	_expect(3, {"place": 2, "gain": 2}, "results")


func test_the_kind_is_the_one_played_on_results_and_the_next_on_the_board() -> void:
	_trio()
	_start()
	party.kinds = [RALLY, SHAPE]
	_race([1, 2, 3])
	_tick()
	_expect(1, {"kind": "rally"}, "results")
	_next_and_watch()
	_tick()
	_expect(1, {"phase": "board", "kind": "shape", "game": 1}, "board")
	_next()
	_tick()
	_expect(1, {"phase": "teams", "kind": "shape", "game": 2}, "the sides of the second game")
	past_goal(party)
	_tick()
	_expect(1, {"phase": "card", "kind": "shape", "game": 2}, "second card")


func test_the_board_places_by_points_and_equal_points_share_the_better_place() -> void:
	_trio()
	_start()
	_race([1, 2, 3])
	_next_and_watch()
	_tick()
	# Start, game, results, moment, board.
	_expect(3, {"turn": 5, "phase": "board", "game": 1, "place": 3, "points": 1, "gain": 0, "who": ""}, "board")
	_next()
	_race([2, 1, 3])
	_next_and_watch()
	_tick()
	# 3 + 2, 2 + 3 and 1 + 1.
	_expect(1, {"place": 1, "points": 5, "game": 2}, "board")
	_expect(2, {"place": 1, "points": 5}, "board")
	_expect(3, {"place": 3, "points": 2}, "board")


func test_the_end_names_the_one_champion() -> void:
	_trio()
	_start()
	_race([1, 2, 3])
	_next_and_watch()
	_next()
	_race([2, 1, 3])
	_next_and_watch()
	_next()
	_race([3, 1, 2])
	_next_and_watch()
	_tick()
	# The last game counts double: 5 + 4, 5 + 2 and 2 + 6.
	_expect(1, {"phase": "end", "game": 3, "kind": "", "place": 1, "points": 9, "gain": 0, "who": LEO}, "end")
	_expect(2, {"place": 3, "points": 7, "who": LEO}, "end")
	_expect(3, {"place": 2, "points": 8, "who": LEO}, "end")


func test_the_end_names_nobody_when_champions_share() -> void:
	_trio()
	_start()
	_race([1, 2, 3])
	_next_and_watch()
	_next()
	_race([2, 1, 3])
	phones.asked(1, "end", party.turn)
	_tick()
	_expect(1, {"phase": "end", "game": 2, "place": 1, "who": ""}, "end")
	_expect(3, {"place": 3, "who": ""}, "end")


# Alone, the big screen's crown is for a tower that reaches it, and so is the phone's. A floor is 2 parts and one a
# star; 3 games want 4 floors of 4 parts, 16: three 3-star floors are 15, floors of 3, 3, 1 and 1 stars are 16.
func test_alone_the_end_gives_place_1_only_to_a_tower_that_reaches_the_crown() -> void:
	for spec: Array in [[[3, 3, 3], 0], [[3, 3, 1, 1], 1]]:
		_room(1)
		phones.named(1, "Leo")
		var leo := party.player(1)
		for stars: int in spec[0]:
			leo.entries.append(Entry.of("", stars))
			leo.points += stars
		party.end_party()
		_tick()
		_expect(1, {"phase": "end", "place": spec[1]}, "alone, floors of %s stars" % [spec[0]])


func test_a_party_ended_in_its_first_game_played_none() -> void:
	_trio()
	_start()
	phones.asked(1, "end", party.turn)
	_tick()
	# Nobody has a point, so there is no champion and no phone shows place 1 and its crown.
	_expect(1, {"phase": "end", "game": 0, "kind": "", "place": 0, "who": ""}, "end")
	_expect(3, {"place": 0}, "end")


func test_a_skipped_game_leaves_the_board_without_a_winner() -> void:
	_trio()
	_start()
	_race([1, 2, 3])
	_next_and_watch()
	_next()
	phones.asked(1, "skip", party.turn)
	_tick()
	_expect(2, {"phase": "board", "game": 2, "place": 2, "points": 2, "gain": 0, "who": ""}, "board after a skip")


func test_a_pause_names_who_paused() -> void:
	_trio()
	_start()
	_race([1, 2, 3])
	phones.asked(2, "pause", party.turn)
	_tick()
	_expect(3, {"paused": true, "phase": "results", "who": ANN}, "paused by a player")
	_expect(2, {"paused": true, "who": ANN, "place": 2, "gain": 2}, "paused by this player")


func test_a_pause_by_the_screen_or_nobody_names_nobody() -> void:
	for by: int in [Party.SCREEN, Party.NOBODY]:
		_trio()
		_start()
		_race([3, 2, 1])
		party.pause(by)
		_tick()
		_expect(1, {"paused": true, "who": ""}, "paused by %d" % by)


func test_the_leader_is_the_first_here_in_seat_order() -> void:
	_trio()
	phones.gone(1)
	_tick()
	_expect(2, {"lead": true}, "leader gone")
	_expect(3, {"lead": false}, "leader gone")
	phones.came(1, 1)
	_tick()
	_expect(1, {"lead": true}, "leader back")
	_expect(2, {"lead": false}, "leader back")


func test_the_length_is_told() -> void:
	_trio()
	party.set_length(7)
	_tick()
	_expect(1, {"games": 7}, "lobby")


func test_a_name_of_the_next_party_is_not_the_last_winner() -> void:
	_trio()
	_start()
	_race([1, 2, 3])
	phones.asked(1, "end", party.turn)
	phones.asked(1, "fresh", party.turn)
	_tick()
	_expect(2, {"phase": "lobby", "game": 0, "points": 0, "gain": 0, "place": 0, "who": ""}, "new party")


func test_the_longest_name_is_told_whole() -> void:
	_trio()
	phones.named(1, "Abcdefghij")
	_start()
	_race([1, 2, 3])
	_tick()
	# "Abcdefghij" in base64.
	_expect(2, {"who": "QWJjZGVmZ2hpag=="}, "results")


func _expect_buttons(number: int, ready: bool, can_start: bool, when: String) -> void:
	_expect(number, {"ready": ready, "can_start": can_start}, when)


func test_each_phone_hears_its_own_ready_and_the_leader_alone_that_start_works() -> void:
	_room(3)
	_tick()
	_expect_buttons(1, false, false, "nobody ready")
	phones.asked(1, "ready", 0)
	phones.asked(2, "ready", 0)
	_tick()
	_expect_buttons(1, true, false, "one still to say it")
	_expect_buttons(2, true, false, "one still to say it")
	_expect_buttons(3, false, false, "one still to say it")
	phones.asked(3, "ready", 0)
	_tick()
	_expect_buttons(1, true, true, "all ready")
	# Player 2 does not lead, so Start would not be taken from them.
	_expect_buttons(2, true, false, "all ready")
	phones.asked(3, "unready", 0)
	_tick()
	_expect_buttons(1, true, false, "taken back")
	_expect_buttons(3, false, false, "taken back")


func test_a_returning_phone_hears_that_it_was_ready() -> void:
	_trio()
	_tick()
	phones.gone(2)
	phones.came(2, 2)
	_tick()
	_expect_buttons(2, true, false, "back")


func test_an_away_player_who_is_not_ready_holds_start_back_for_30_s() -> void:
	_room(2)
	phones.asked(1, "ready", 0)
	phones.gone(2)
	party.step(AWAY_LIMIT_MS - 1)
	_tick()
	_expect_buttons(1, true, false, "still counted")
	party.step(1)
	_tick()
	_expect_buttons(1, true, true, "counted no more")


func test_the_next_leader_hears_that_start_works() -> void:
	_trio()
	phones.gone(1)
	_tick()
	_expect_buttons(2, true, true, "leads now")
	_expect_buttons(3, true, false, "does not lead")


func test_outside_the_lobby_nobody_is_ready_and_start_does_not_work() -> void:
	_trio()
	_start()
	_tick()
	_expect_buttons(1, false, false, "card")
	party.step(CARD_MS)
	_tick()
	_expect_buttons(1, false, false, "game")
	_race([1, 2, 3])
	_tick()
	_expect_buttons(1, false, false, "results")
	_next_and_watch()
	_tick()
	_expect_buttons(1, false, false, "board")
	phones.asked(1, "end", party.turn)
	_tick()
	_expect_buttons(1, false, false, "end")
