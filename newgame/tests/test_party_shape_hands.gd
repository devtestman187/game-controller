## The phones as hands in the party's Shape Race: the stick, the taps, 500 ms of silence, leaving and coming back, and
## what each phone is told. A hand moves 48 units a second, so 4.8 in a picture of 100 ms.
extends "res://tests/party_shape_case.gd"

const Hand := preload("res://scripts/shape/shape_hand.gd")
const ShapeEvent := preload("res://scripts/shape/shape_event.gd")


func test_the_stick_moves_the_hand_in_both_directions() -> void:
	var of_match := _two()
	if of_match == null:
		return
	var from := of_match.hand_of(0).pointer
	say(1, 0.6, -0.8)
	pictures(1)
	# 4.8 units along (0.6, -0.8).
	var moved := of_match.hand_of(0).pointer - from
	check(moved.distance_to(Vector2(2.88, -3.84)) < 0.01, "moved %s" % moved)


func test_after_500_ms_of_silence_the_stick_lets_go_and_the_piece_stays() -> void:
	var of_match := _two()
	if of_match == null:
		return
	_point_at_piece(of_match, 0, 0)
	say(1)
	say(1, 0.0, 0.0, 0, 1)
	pictures(1)
	check(of_match.hand_of(0).held >= 0, "picked up")
	var from := of_match.hand_of(0).pointer
	say(1, 1.0, 0.0, 0, 1)
	pictures(10)
	# Four pictures push it, the fifth is 500 ms after the message: 4 x 4.8.
	var moved := of_match.hand_of(0).pointer.x - from.x
	check(absf(moved - 19.2) < 0.01, "moved %s" % moved)
	check(of_match.hand_of(0).held >= 0, "still held")


func test_two_quick_taps_between_two_pictures_pick_up_and_put_down() -> void:
	var of_match := _two()
	if of_match == null:
		return
	_point_at_piece(of_match, 0, 0)
	say(1)
	say(1, 0.0, 0.0, HandInput.GRAB, 1)
	say(1, 0.0, 0.0, 0, 1)
	say(1, 0.0, 0.0, HandInput.GRAB, 2)
	say(1, 0.0, 0.0, 0, 2)
	pictures(1)
	var hand := of_match.hand_of(0)
	eq(hand.held, -1, "put down again")
	eq(hand.happenings, 1, "it was let go")
	eq(game.events.filter(func(event: ShapeEvent) -> bool: return event.kind == ShapeEvent.Kind.PICKUP).size(), 1,
		"picked up once")


func test_a_tap_in_the_count_and_in_a_pause_takes_nothing() -> void:
	make(2, [0, 1])
	var of_match := start_and_wait()
	if of_match == null:
		return
	_point_at_piece(of_match, 0, 0)
	say(1)
	say(1, 0.0, 0.0, 0, 1)
	pictures(COUNT_PICTURES + 1)
	eq(of_match.hand_of(0).held, -1, "in the count")
	game.hold(true, true)
	say(1, 0.0, 0.0, 0, 2)
	pictures(1)
	game.hold(false, true)
	game.go_on()
	eq(game.count_left_ms, 3000, "a count again")
	var left := of_match.time_left_s
	pictures(COUNT_PICTURES)
	eq([of_match.hand_of(0).held, of_match.time_left_s], [-1, left], "nothing taken, no time gone")
	say(1, 0.0, 0.0, 0, 3)
	pictures(1)
	check(of_match.hand_of(0).held >= 0, "a tap after the count counts")


func test_a_leaver_puts_the_piece_down_and_a_held_grab_takes_nothing_on_the_way_back() -> void:
	var of_match := _two()
	if of_match == null:
		return
	_point_at_piece(of_match, 0, 0)
	say(1)
	say(1, 0.0, 0.0, 0, 1)
	pictures(1)
	var piece := of_match.hand_of(0).held
	check(piece >= 0, "picked up")
	game.gone(1)
	eq([of_match.hand_of(0).held, of_match.hand_of(0).away], [-1, true], "put down")
	game.came(1, 1)
	eq(of_match.hand_of(0).away, false, "the hand again")
	_point_at_piece(of_match, 0, piece)
	# The new connection's first words: Grab is down already.
	say(1, 0.0, 0.0, HandInput.GRAB, 1)
	pictures(2)
	say(1, 0.0, 0.0, HandInput.GRAB, 1)
	pictures(2)
	eq(of_match.hand_of(0).held, -1, "nothing while it is held")
	say(1, 0.0, 0.0, 0, 1)
	say(1, 0.0, 0.0, HandInput.GRAB, 2)
	pictures(1)
	eq(of_match.hand_of(0).held, piece, "a fresh press takes it")


func test_a_seat_with_a_new_connection_brings_no_taps_from_before() -> void:
	make(2, [0, 1])
	# Taps counted on the old connection, then a new one that starts its count at 0.
	say(1, 0.0, 0.0, 0, 20)
	game.gone(1)
	game.came(1, 1)
	var of_match := play()
	if of_match == null:
		return
	_point_at_piece(of_match, 0, 0)
	say(1)
	pictures(3)
	eq(of_match.hand_of(0).happenings, 0, "nothing happened")


# A phone's page for a new game counts its taps from 0 again: a reader kept from the game before would find 27.
func test_the_next_game_takes_nothing_from_a_count_that_starts_anew() -> void:
	var of_match := _two()
	if of_match == null:
		return
	say(1)
	say(1, 0.0, 0.0, 0, 5)
	pictures(1)
	game.stop()
	of_match = play()
	if of_match == null:
		return
	_point_at_piece(of_match, 0, 0)
	say(1)
	pictures(10)
	eq([of_match.hand_of(0).held, of_match.hand_of(0).happenings], [-1, 0], "nothing taken")


func test_a_side_that_is_away_for_30_s_loses() -> void:
	var of_match := _two()
	if of_match == null:
		return
	game.gone(2)
	var left := of_match.time_left_s
	pictures(299)
	eq(game.result(players), null, "29.9 s: still waiting")
	pictures(2 + END_PICTURES)
	var result := game.result(players) as SideResult
	check(result != null, "over")
	if result == null:
		return
	eq([result.winner, of_match.why, of_match.time_left_s], [0, Match.Why.AWAY, left], "Left wins, no time gone")


func test_each_phone_is_told_its_hand() -> void:
	make(2, [0, 1])
	check(game.start(players, 5), "started")
	game.step(0, 0.0)
	if game.game_match == null:
		eq([server.hands[1].phase, server.hands[2].side], [Message.PHASE_WAIT, 1], "getting ready")
	var of_match := start_and_wait()
	if of_match == null:
		return
	eq([server.hands[1].phase, server.hands[1].holding, server.hands[1].side], [Message.PHASE_COUNT, false, 0], "count")
	pictures(COUNT_PICTURES)
	_point_at_piece(of_match, 1, 0)
	say(2)
	say(2, 0.0, 0.0, 0, 1)
	pictures(1)
	var piece := of_match.boards[1].puzzle.pieces[of_match.hand_of(1).held]
	var told := server.hands[2]
	eq([told.phase, told.holding, told.side], [Message.PHASE_RACE, true, 1], "holding")
	# 0xRRGGBB, red highest.
	var rgb := piece.color.r8 * 65536 + piece.color.g8 * 256 + piece.color.b8
	eq([told.rgb, told.heavy], [rgb, int(of_match.hand_of(1).weight)], "its color and weight")


func _two() -> Match:
	make(2, [0, 1])
	return play()


# Puts the player's hand on that piece of their board, so that a tap takes it.
func _point_at_piece(of_match: Match, player: int, piece: int) -> void:
	of_match.hand_of(player).pointer = of_match.board_of(player).lies[piece].pos
