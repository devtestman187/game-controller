## The Shape Race's moments during the round: each is told with the right facts and within its limits. The match is
## set by hand (hosts_boards.gd): color numbers 3 (teal) on the left and 2 (purple) on the right.
extends "res://tests/case.gd"

const HostsShape := preload("res://scripts/party/screens/hosts_shape.gd")
const Long := preload("res://scripts/party/screens/hosts_shape_long.gd")
const Ear := preload("res://tests/hosts_ear.gd")
const Boards := preload("res://tests/hosts_boards.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")

const TEAL := 3
const PURPLE := 2
## The step of the made-up time.
const STEP_S := 0.1

const READY := "man-ready-set-build"
const LONG_TEAL := "man-teal-has-the-long-rectangle-but-where-does-it-go"
const LONG_PURPLE := "man-purple-has-the-long-rectangle-but-where-does-it-go"
const SPIN := "woman-spin-it-around-to-make-it-fit"
const NICE_TRY := "woman-nice-try-but-not-there"
const FITS := "man-it-fits"
const TWO := "man-two-at-once-great-teamwork"
const TIED := "man-its-all-tied-up"
const LEFT_LEADS := "man-left-takes-the-lead"
const RIGHT_LEADS := "man-right-takes-the-lead"
const HALF := "woman-half-the-picture-is-done"
const ONE_LEFT := "woman-just-one-piece-to-go"
const TEN := "man-ten-more-seconds"


## Counts how often a fit is looked up.
class CountingTwins extends "res://scripts/shape/shape_twins.gd":
	var asked := 0

	func angle(piece: int, slot: int) -> float:
		asked += 1
		return super(piece, slot)


var _ear: Ear
var _reader: HostsShape
var _match: Match
var _colors: Array[int] = [TEAL, PURPLE]


func _make(one_team := false) -> void:
	_ear = Ear.new()
	_reader = HostsShape.new(_ear)
	_match = Boards.two_of_one_team() if one_team else Boards.two_teams()
	_reader.picture(_match, _colors)
	_ear.told.clear()


func unmount() -> void:
	super()
	if _ear != null:
		_ear.free()
		_ear = null


func _run(seconds: float) -> void:
	for i in roundi(seconds / STEP_S):
		_match.elapsed_s += STEP_S
		_match.time_left_s -= STEP_S
		_reader.picture(_match, _colors)


func _place(side: int, count := 1, seat := 0) -> void:
	Boards.place(_match.boards[side], seat, count)
	_run(STEP_S)


func _count(slug: String) -> int:
	return _ear.leads().count(slug)


func _only(slugs: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(_ear.leads().filter(func(slug: String) -> bool: return slugs.has(slug)))
	return out


func test_ready_set_build_is_told_once_as_the_round_opens() -> void:
	_ear = Ear.new()
	_reader = HostsShape.new(_ear)
	_match = Boards.two_teams()
	_reader.picture(_match, _colors)
	_run(2.0)
	eq(_ear.leads(), [READY] as Array[String], "told")
	check(not _ear.told.is_empty() and _ear.told[0].free, "free of the quiet rules, as the count")


func test_a_round_come_upon_in_its_middle_has_no_ready() -> void:
	_ear = Ear.new()
	_reader = HostsShape.new(_ear)
	_match = Boards.two_teams()
	_match.elapsed_s = 20.0
	_reader.picture(_match, _colors)
	eq(_ear.told.size(), 0, "told")
	_match.elapsed_s += STEP_S
	Boards.place(_match.boards[0], 0)
	_reader.picture(_match, _colors)
	eq(_ear.leads(), [FITS] as Array[String], "but it follows on")


func test_only_a_bar_three_times_as_long_as_wide_is_long() -> void:
	var rect := func(w: float, h: float) -> Outline:
		return Outline.new(Outline.Kind.RECT, Outline.rect_corners(w, h))
	check(Long.is_long_bar(rect.call(9.0, 3.0)), "9 by 3")
	check(Long.is_long_bar(rect.call(3.0, 22.0)), "3 by 22, standing")
	check(not Long.is_long_bar(rect.call(8.9, 3.0)), "8.9 by 3")
	check(not Long.is_long_bar(rect.call(5.0, 5.0)), "a square")
	var hull := Loader.new().load_puzzle("boat").pieces[Boards.HULL].outline
	check(not Long.is_long_bar(hull), "the trapezoid hull is no rectangle")


func test_a_long_piece_held_4_s_and_not_turned_right_is_asked_about_once() -> void:
	_make()
	# The mast is right at 0 and 180 degrees.
	Boards.hold(_match.boards[0], 0, Boards.MAST, 3.9, 90.0)
	_run(STEP_S)
	eq(_ear.leads(), [] as Array[String], "not yet at 3.9 s")
	_match.boards[0].hands[0].held_s = 4.0
	_run(0.5)
	eq(_ear.leads(), [LONG_TEAL] as Array[String], "told once")
	eq(_ear.answer(), SPIN, "still not turned right")
	check(_ear.told[-1].still.call(), "still true")
	_match.boards[0].lies[Boards.MAST].angle_deg = 180.0
	eq(_ear.answer(), "", "turned right meanwhile")
	check(not _ear.told[-1].still.call(), "nor is the question")


func test_a_long_piece_turned_right_and_other_shapes_are_not_asked_about() -> void:
	_make()
	Boards.hold(_match.boards[0], 0, Boards.MAST, 6.0, 0.0)
	Boards.hold(_match.boards[1], 0, Boards.HULL, 6.0, 90.0)
	_run(1.0)
	eq(_ear.leads(), [] as Array[String], "told")


# Held still, the piece's fit is looked up in the first picture only; turned, or with a piece placed, it is again.
func test_a_long_piece_held_still_is_not_looked_up_in_every_picture() -> void:
	_make()
	var board := _match.boards[0]
	var twins := CountingTwins.new(board.puzzle)
	board.twins = twins
	Boards.hold(board, 0, Boards.MAST, 6.0, 0.0)
	_run(STEP_S)
	check(twins.asked > 0, "looked up")
	twins.asked = 0
	_run(1.0)
	eq(twins.asked, 0, "in 10 more pictures")
	_place(0)
	check(twins.asked > 0, "a piece was placed")
	board.lies[Boards.MAST].angle_deg = 90.0
	_run(STEP_S)
	eq(_only([LONG_TEAL]), [LONG_TEAL] as Array[String], "turned away: asked about")


func test_each_player_is_asked_about_at_most_once_a_round() -> void:
	_make()
	Boards.hold(_match.boards[0], 0, Boards.MAST, 4.0, 90.0)
	_run(0.5)
	Boards.let_go(_match.boards[0], 0)
	_run(0.5)
	Boards.hold(_match.boards[0], 0, Boards.BOOM, 4.0, 90.0)
	_run(0.5)
	eq(_ear.leads(), [LONG_TEAL] as Array[String], "one for teal")
	Boards.hold(_match.boards[1], 0, Boards.BOOM, 4.0, 90.0)
	_run(0.5)
	eq(_ear.leads(), [LONG_TEAL, LONG_PURPLE] as Array[String], "purple has its own")


func test_nice_try_is_told_at_most_once_in_20_s() -> void:
	_make()
	Boards.wrong(_match.boards[0], 0)
	_run(STEP_S)
	eq(_ear.leads(), [NICE_TRY] as Array[String], "told")
	_run(19.0)
	Boards.wrong(_match.boards[1], 0)
	_run(STEP_S)
	eq(_count(NICE_TRY), 1, "19.2 s later")
	_run(1.0)
	Boards.wrong(_match.boards[1], 0)
	_run(STEP_S)
	eq(_count(NICE_TRY), 2, "past 20 s")


func test_it_fits_is_told_for_the_first_piece_and_then_every_fourth() -> void:
	_make(true)
	var told: Array[int] = []
	# Nine s apart: the 8 s rule does not come into it. Six pieces: the first and the fifth.
	for number in range(1, 7):
		_place(0)
		told.append(_count(FITS))
		_run(9.0)
	eq(told, [1, 1, 1, 1, 2, 2] as Array[int], "told after each piece")


func test_it_fits_is_never_told_twice_in_8_s() -> void:
	_make(true)
	_place(0)
	_run(1.5)
	for i in 4:
		_place(0)
		_run(1.5)
	# The fifth piece came 6.4 s after the first line, the next one comes 8 s after it.
	eq(_count(FITS), 1, "the fifth is too soon")
	_place(0)
	eq(_count(FITS), 2, "the next one, past 8 s")


func test_two_pieces_of_one_board_by_two_players_within_1_s() -> void:
	_make(true)
	_place(0, 1, 0)
	_run(0.7)
	_place(0, 1, 1)
	eq(_count(TWO), 1, "0.9 s apart")
	_run(3.0)
	_place(0, 1, 0)
	_run(1.0)
	_place(0, 1, 1)
	eq(_count(TWO), 1, "1.2 s apart")
	_run(3.0)
	_place(0, 1, 0)
	_place(0, 1, 0)
	eq(_count(TWO), 1, "one player twice")


func test_a_piece_on_each_board_is_not_two_at_once() -> void:
	_make()
	_place(0)
	_place(1)
	eq(_count(TWO), 0, "told")


func test_tied_is_told_when_level_again_with_2_pieces_each() -> void:
	_make()
	_place(0)
	_place(1)
	eq(_count(TIED), 0, "one each")
	_place(0)
	_run(3.0)
	eq(_count(TIED), 0, "Left is ahead")
	_place(1)
	eq(_count(TIED), 1, "two each")
	_run(3.0)
	eq(_count(TIED), 1, "once")


func test_level_without_a_lead_is_not_tied() -> void:
	_make()
	Boards.place(_match.boards[0], 0, 2)
	Boards.place(_match.boards[1], 0, 2)
	_run(2.0)
	eq(_count(TIED), 0, "both placed two at once")


func test_a_lead_is_told_once_it_has_lasted_1_s_and_not_for_the_first_piece() -> void:
	_make()
	_place(0)
	_run(3.0)
	eq(_only([LEFT_LEADS]), [] as Array[String], "the first piece")
	_place(0)
	# The second piece stood at this picture; 0.9 s more.
	_run(0.9)
	eq(_count(LEFT_LEADS), 0, "held 0.9 s")
	_run(0.2)
	eq(_count(LEFT_LEADS), 1, "held 1.1 s")
	_run(5.0)
	eq(_count(LEFT_LEADS), 1, "once")


func test_the_other_side_passing_is_told_and_an_old_lead_is_not() -> void:
	_make()
	_place(0, 2)
	_run(1.2)
	var old: Moment = _ear.told[-1]
	check(old.still.call(), "Left still leads")
	_place(1, 3)
	check(not old.still.call(), "not any more")
	_run(1.2)
	eq(_only([LEFT_LEADS, RIGHT_LEADS]), [LEFT_LEADS, RIGHT_LEADS] as Array[String], "told")


func test_half_and_one_piece_to_go_come_once_for_the_first_board_there() -> void:
	_make()
	# 8 pieces: half is 4, one to go at 7.
	_place(0, 3)
	eq(_count(HALF), 0, "3 of 8")
	_place(0)
	eq(_count(HALF), 1, "4 of 8")
	_place(1, 4)
	eq(_count(HALF), 1, "the other board gets there second")
	_place(0, 2)
	eq(_count(ONE_LEFT), 0, "6 of 8")
	_place(0)
	eq(_count(ONE_LEFT), 1, "7 of 8")
	_place(1, 3)
	eq(_count(ONE_LEFT), 1, "once")


func test_nothing_lesser_is_told_for_8_s_after_one_piece_to_go() -> void:
	_make()
	_place(0, 7)
	_ear.told.clear()
	_run(1.0)
	Boards.wrong(_match.boards[1], 0)
	_run(STEP_S)
	eq(_ear.leads(), [] as Array[String], "hushed")
	_run(8.0)
	Boards.wrong(_match.boards[1], 0)
	_run(STEP_S)
	eq(_only([NICE_TRY]), [NICE_TRY] as Array[String], "and then back")


func test_ten_more_seconds_is_told_once_as_10_s_are_left() -> void:
	_make()
	_match.time_left_s = 10.35
	_run(0.3)
	eq(_count(TEN), 0, "10.05 s left")
	_run(0.1)
	eq(_count(TEN), 1, "9.95 s left")
	check(_ear.told[-1].free, "free of the quiet rules")
	_run(3.0)
	eq(_count(TEN), 1, "once")


func test_one_team_hears_nothing_of_sides() -> void:
	_make(true)
	for i in 7:
		_place(0, 1, i % 2)
		_run(3.0)
	eq(_only([TIED, LEFT_LEADS, RIGHT_LEADS]), [] as Array[String], "told")
	eq(_count(HALF), 1, "the rest stays")


func test_a_lone_player_s_round_is_heard_too() -> void:
	_ear = Ear.new()
	_reader = HostsShape.new(_ear)
	var round_ := Boards.lone()
	_reader.picture_alone(round_, TEAL)
	Boards.hold(round_.board, 0, Boards.MAST, 4.0, 90.0)
	round_.elapsed_s = 5.0
	_reader.picture_alone(round_, TEAL)
	Boards.let_go(round_.board, 0)
	Boards.place(round_.board, 0, 7)
	round_.elapsed_s = 20.0
	round_.time_left_s = 9.0
	_reader.picture_alone(round_, TEAL)
	# One picture has both the last two: "Ten more seconds." is the more important and is told first.
	eq(_only([READY, LONG_TEAL, ONE_LEFT, TEN]), [READY, LONG_TEAL, TEN, ONE_LEFT] as Array[String], "told")
	eq(_only([TIED, LEFT_LEADS, RIGHT_LEADS]), [] as Array[String], "no sides")


func test_the_next_match_starts_afresh_and_leaving_forgets() -> void:
	_make()
	_place(0, 4)
	_match = Boards.two_teams()
	_reader.picture(_match, _colors)
	_place(0, 4)
	eq(_count(HALF), 2, "half again")
	var forgot := _ear.forgot
	_reader.leave()
	_reader.leave()
	eq(_ear.forgot, forgot + 1, "forgotten once")
