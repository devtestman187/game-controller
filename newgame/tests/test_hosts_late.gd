## How late each moment may start: 1 s as a rule, 3 s for the Shape Race's half done, one to go and two at once, 4 s
## for an ending. Every recording is a tone, 1 s long unless a test says otherwise.
extends "res://tests/case.gd"

const Talk := preload("res://scripts/sound/hosts_talk.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")
const Loader := preload("res://tests/hosts_loader.gd")
const Ear := preload("res://tests/hosts_ear.gd")
const Boards := preload("res://tests/hosts_boards.gd")
const Race := preload("res://tests/hosts_race.gd")
const HostsShape := preload("res://scripts/party/screens/hosts_shape.gd")
const Rally := preload("res://scripts/party/screens/hosts_rally.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Match := preload("res://scripts/shape/shape_match.gd")

const STEP_S := 0.05
const HALF := "woman-half-the-picture-is-done"
const ONE_LEFT := "woman-just-one-piece-to-go"
const TWO := "man-two-at-once-great-teamwork"
const DID_IT := "man-they-did-it"
const ALL := "woman-great-job-everybody"

var _talk: Talk
var _ear: Ear
var _said: Array[String] = []
var _colors: Array[int] = [3, 2]


func unmount() -> void:
	super()
	if _talk != null:
		_talk.free()
		_talk = null
	if _ear != null:
		_ear.free()
		_ear = null


func _make_talk(lengths: Dictionary[String, float]) -> void:
	_talk = Talk.new()
	var loader := Loader.new()
	loader.lengths = lengths
	_talk.takes.loader = loader
	_talk.takes.exists = func(path: String) -> bool: return path.ends_with("-1.ogg")
	tree.root.add_child(_talk)
	_talk.set_process(false)
	_talk.set_on(true)
	var slugs: Array[String] = HostsShape.slugs()
	slugs.append_array(["man-a", "man-b", "man-c", "man-long", "woman-its-a-boat"])
	_talk.load_ahead(slugs)
	_talk.step(0.0)
	_said.clear()
	_talk.started.connect(func(slug: String) -> void: _said.append(slug))


func _talk_for(seconds: float) -> void:
	for i in roundi(seconds / STEP_S):
		_talk.step(STEP_S)


func _moment(words: String, rank := Moment.Rank.MINOR, late_s := 1.0) -> Moment:
	var out := Moment.new(Line.new(words), rank)
	out.late_s = late_s
	return out


# A free sentence of that length is running, so the next has to wait for its end.
func _busy(length_s: float) -> void:
	_make_talk({"man-long": length_s})
	_talk.say(_moment("man-long", Moment.Rank.MUST))
	_said.clear()


func test_an_ending_waits_up_to_4_s() -> void:
	for length: float in [3.9, 4.2]:
		_busy(length)
		_talk.say(_moment("man-a", Moment.Rank.WIN, 4.0))
		_talk_for(5.0)
		var want: Array[String] = []
		if length < 4.0:
			want = ["man-a"]
		eq(_said, want, "behind %s s" % length)
		_talk.free()
		_talk = null


func test_nothing_lesser_starts_before_a_waiting_ending() -> void:
	_busy(3.0)
	_talk.say(_moment("man-a", Moment.Rank.WIN, 4.0))
	_talk.say(_moment("man-b", Moment.Rank.NEWS))
	_talk.say(_moment("man-c", Moment.Rank.MUST))
	_talk_for(3.5)
	eq(_said, ["man-a"] as Array[String], "the ending first")


func test_a_waiting_line_keeps_its_place_from_its_equals_with_less_time() -> void:
	_busy(2.0)
	# Free of the quiet rule, so that only the running sentence is waited for.
	_talk.say(_moment("man-a", Moment.Rank.MUST, 3.0))
	_talk.say(_moment("man-b", Moment.Rank.MUST))
	_talk_for(6.0)
	eq(_said, ["man-a"] as Array[String], "not replaced")


# A running exchange and the quiet after it are longer than 3 s together: the 3 s count from when nobody talks.
func test_a_patient_line_counts_its_wait_only_once_nobody_talks() -> void:
	for patient: bool in [true, false]:
		_make_talk({})
		_talk.say(_moment("man-a"))
		_said.clear()
		var next := _moment("man-b", Moment.Rank.NEWS, 3.0)
		next.patient = patient
		_talk.say(next)
		# Said at 4 s: 1 s of the running line and 3 s of quiet.
		_talk_for(3.9)
		eq(_said, [] as Array[String], "not before the quiet is over")
		_talk_for(0.3)
		var want: Array[String] = []
		if patient:
			want = ["man-b"]
		eq(_said, want, "patient %s" % patient)
		_talk.free()
		_talk = null


func _shape(game_match: Match) -> HostsShape:
	_ear = Ear.new()
	var reader := HostsShape.new(_ear)
	reader.picture(game_match, _colors)
	_ear.told.clear()
	return reader


func _step(reader: HostsShape, game_match: Match) -> void:
	game_match.elapsed_s += 0.1
	reader.picture(game_match, _colors)


func _told(slug: String) -> Moment:
	var at := _ear.leads().find(slug)
	return null if at < 0 else _ear.told[at]


func test_half_one_to_go_and_two_at_once_may_wait_3_s() -> void:
	var game_match := Boards.two_of_one_team()
	var reader := _shape(game_match)
	# 8 pieces: two at once with pieces 1 and 2, half at 4, one to go at 7.
	Boards.place(game_match.boards[0], 0)
	Boards.place(game_match.boards[0], 1)
	_step(reader, game_match)
	Boards.place(game_match.boards[0], 0, 2)
	_step(reader, game_match)
	var half := _told(HALF)
	var two := _told(TWO)
	Boards.place(game_match.boards[0], 0, 3)
	_step(reader, game_match)
	var one := _told(ONE_LEFT)
	check(half != null and two != null and one != null, "all told")
	if half == null or two == null or one == null:
		return
	eq([half.late_s, two.late_s, one.late_s], [3.0, 3.0, 3.0], "late")
	eq([half.patient, two.patient, one.patient], [true, true, true], "patient")
	eq(one.rank, Moment.Rank.NEWS, "one to go outranks It fits and Nice try")


func test_half_holds_until_a_board_is_two_pieces_beyond_it() -> void:
	var game_match := Boards.two_teams()
	var reader := _shape(game_match)
	Boards.place(game_match.boards[0], 0, 4)
	_step(reader, game_match)
	var half := _told(HALF)
	check(half != null and half.still.is_valid(), "told")
	if half == null:
		return
	Boards.place(game_match.boards[1], 0, 5)
	check(half.still.call(), "5 of 8, one beyond half")
	Boards.place(game_match.boards[1], 0)
	check(not half.still.call(), "6 of 8")


func test_one_to_go_holds_only_while_exactly_one_is_left() -> void:
	var game_match := Boards.two_teams()
	var reader := _shape(game_match)
	Boards.place(game_match.boards[0], 0, 7)
	_step(reader, game_match)
	var one := _told(ONE_LEFT)
	check(one != null and one.still.is_valid(), "told")
	if one == null:
		return
	check(one.still.call(), "7 of 8")
	Boards.place(game_match.boards[0], 0)
	check(not one.still.call(), "8 of 8")


func test_half_is_heard_after_the_quiet_following_another_line() -> void:
	_make_talk({})
	var game_match := Boards.two_teams()
	var reader := HostsShape.new(_talk)
	game_match.elapsed_s = 1.0
	reader.picture(game_match, _colors)
	_talk.say(_moment("man-a"))
	# The line ends at 1 s; 1.5 s later 2.5 s of quiet are left to wait.
	_talk_for(2.5)
	Boards.place(game_match.boards[0], 0, 4)
	_step(reader, game_match)
	_talk_for(3.0)
	eq(_said, ["man-a", HALF] as Array[String], "heard")


func test_an_ending_of_the_shape_race_may_wait_4_s() -> void:
	for why: Match.Why in [Match.Why.FULL_BOARD, Match.Why.TIME_UP]:
		var game_match := Boards.two_teams()
		var reader := _shape(game_match)
		game_match.phase = Match.Phase.OVER
		game_match.why = why
		game_match.winner = 0
		reader.picture(game_match, _colors)
		var slug := DID_IT if why == Match.Why.FULL_BOARD else ALL
		eq(_ear.leads(), [slug] as Array[String], "told")
		eq(_ear.told[0].late_s if not _ear.told.is_empty() else 0.0, 4.0, slug)
		_ear.free()
		_ear = null


func test_a_race_s_last_lap_and_win_may_wait_4_s_and_its_count_1_s() -> void:
	_ear = Ear.new()
	var rally := Rally.new(_ear)
	var race := Race.new(3, [RacePlayer.new("p0", 3), RacePlayer.new("p1", 2)] as Array[RacePlayer])
	race.count_left_s = 3.0
	rally.picture(race, 0)
	race.count_left_s = 0.0
	race.sim.race_time_s = 10.0
	race.place_at("p0", race.sim.track.length() * 2.0 + 1.0)
	race.place_at("p1", 2.0)
	rally.picture(race, 0)
	race.finish("p0", 60.0)
	rally.picture(race, 0)
	var limits: Array = []
	for slug: String in ["man-count-3", "man-go", "woman-this-is-the-last-lap", "man-teal-wins"]:
		var moment := _told(slug)
		limits.append(0.0 if moment == null else moment.late_s)
	eq(limits, [1.0, 1.0, 4.0, 4.0], "count, go, last lap, win")
