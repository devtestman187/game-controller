## How the Shape Race's round ends for the hosts, the third sentence of an exchange, colorblind mode, and the same
## match with and without them.
extends "res://tests/case.gd"

const HostsShape := preload("res://scripts/party/screens/hosts_shape.gd")
const Words := preload("res://scripts/party/screens/hosts_shape_words.gd")
const Talk := preload("res://scripts/sound/hosts_talk.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")
const Ear := preload("res://tests/hosts_ear.gd")
const Boards := preload("res://tests/hosts_boards.gd")
const Bot := preload("res://tests/hosts_bot.gd")
const Loader := preload("res://tests/hosts_loader.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")

const TEAL := 3
const PURPLE := 2
const STEP_S := 0.05
const ALL := "woman-great-job-everybody"

var _ear: Ear
var _talk: Talk
var _said: Array[String] = []
var _colors: Array[int] = [TEAL, PURPLE]


func unmount() -> void:
	super()
	if _ear != null:
		_ear.free()
		_ear = null
	if _talk != null:
		_talk.free()
		_talk = null


# The three sentences of the last moment, "" for one it has not.
func _sentences() -> Array[String]:
	var moment: Moment = _ear.told[-1]
	var out: Array[String] = [moment.lead.slug()]
	for ask: Callable in [moment.reply, moment.then]:
		var line: Line = ask.call() if ask.is_valid() else null
		out.append("" if line == null else line.slug())
	return out


# A match taken up in play and then over, as the rules would leave it.
func _end(game_match: Match, why: Match.Why, winner: int) -> void:
	_ear = Ear.new()
	var reader := HostsShape.new(_ear)
	reader.picture(game_match, _colors)
	_ear.told.clear()
	game_match.phase = Match.Phase.OVER
	game_match.why = why
	game_match.winner = winner
	reader.picture(game_match, _colors)
	reader.picture(game_match, _colors)


func test_a_finished_picture_of_two_teams_is_named_and_the_winner_too() -> void:
	for side in 2:
		_end(Boards.two_teams(), Match.Why.FULL_BOARD, side)
		eq(_ear.told.size(), 1, "told once")
		var word := "left" if side == 0 else "right"
		eq(_sentences(), ["man-they-did-it", "woman-its-a-boat", "woman-%s-wins-great-job-everybody" % word]
			as Array[String], "side %d" % side)
		check(_ear.told[-1].rank == Moment.Rank.WIN and _ear.told[-1].free, "the win")
		_ear.free()
		_ear = null


func test_the_sun_has_the_and_every_other_picture_a() -> void:
	eq(Words.name_line("sun"), "woman-its-the-sun", "sun")
	eq(Words.name_line("tractor"), "woman-its-a-tractor", "tractor")


func test_one_team_s_picture_has_no_winner() -> void:
	_end(Boards.two_of_one_team(), Match.Why.FULL_BOARD, 0)
	eq(_sentences(), ["man-they-did-it", "woman-its-a-boat", ALL] as Array[String], "told")


func test_two_boards_full_at_once_name_no_winner() -> void:
	_end(Boards.two_teams(), Match.Why.FULL_BOARD, Match.NOBODY)
	eq(_sentences(), ["man-they-did-it", "woman-its-a-boat", ALL] as Array[String], "told")


func test_time_up_says_only_great_job_everybody() -> void:
	_end(Boards.two_teams(), Match.Why.TIME_UP, 0)
	eq(_ear.leads(), [ALL] as Array[String], "told")
	eq(_sentences(), [ALL, "", ""] as Array[String], "alone")


func test_a_side_that_stayed_away_ends_in_silence() -> void:
	_end(Boards.two_teams(), Match.Why.AWAY, 1)
	eq(_ear.told.size(), 0, "told")


func test_a_lone_player_s_finished_picture_and_time_up() -> void:
	for finished: bool in [true, false]:
		_ear = Ear.new()
		var reader := HostsShape.new(_ear)
		var round_ := Boards.lone()
		reader.picture_alone(round_, TEAL)
		_ear.told.clear()
		round_.phase = Round.Phase.FINISHED if finished else Round.Phase.TIME_UP
		reader.picture_alone(round_, TEAL)
		var want: Array[String] = [ALL, "", ""]
		if finished:
			want = ["man-they-did-it", "woman-its-a-boat", ALL]
		eq(_sentences(), want, "finished %s" % finished)
		_ear.free()
		_ear = null


func _make_talk(recorded: Array[String]) -> void:
	_talk = Talk.new()
	_talk.takes.loader = Loader.new()
	_talk.takes.exists = func(path: String) -> bool:
		return recorded.has(path.get_file().get_basename().trim_suffix("-1")) and path.ends_with("-1.ogg")
	tree.root.add_child(_talk)
	_talk.set_process(false)
	_talk.set_on(true)
	_talk.load_ahead(recorded)
	_talk.step(0.0)
	_said.clear()
	_talk.started.connect(func(slug: String) -> void: _said.append(slug))


func _talk_for(seconds: float) -> void:
	for i in roundi(seconds / STEP_S):
		_talk.step(STEP_S)


func _three() -> Moment:
	var moment := Moment.new(Line.new("man-a"), Moment.Rank.WIN)
	moment.reply = func() -> Line: return Line.new("woman-b")
	moment.then = func() -> Line: return Line.new("woman-c")
	return moment


func test_a_third_sentence_follows_the_answer() -> void:
	_make_talk(["man-a", "woman-b", "woman-c"])
	_talk.say(_three())
	# Three 1 s tones with 0.35 s between: the third starts at 2.7 s.
	_talk_for(2.6)
	eq(_said, ["man-a", "woman-b"] as Array[String], "not yet")
	_talk_for(0.2)
	eq(_said, ["man-a", "woman-b", "woman-c"] as Array[String], "all three")


func test_an_answer_with_no_recording_does_not_take_the_third_along() -> void:
	_make_talk(["man-a", "woman-c"])
	_talk.say(_three())
	_talk_for(3.0)
	eq(_said, ["man-a", "woman-c"] as Array[String], "the third stays")


func test_colorblind_leaves_out_the_color_and_keeps_her_hint() -> void:
	_make_talk(["man-teal-has-the-long-rectangle-but-where-does-it-go", "woman-spin-it-around-to-make-it-fit"])
	_talk.colorblind = true
	var reader := HostsShape.new(_talk)
	var game_match := Boards.two_teams()
	game_match.elapsed_s = 1.0
	Boards.hold(game_match.boards[0], 0, Boards.MAST, 4.0, 90.0)
	reader.picture(game_match, _colors)
	_talk_for(3.0)
	eq(_said, ["woman-spin-it-around-to-make-it-fit"] as Array[String], "said")


# Two hands that wander, grab and drop for 20 s of the match.
func _play(game_match: Match, reader: HostsShape) -> String:
	var bots: Array[Bot] = [Bot.new(7), Bot.new(8)]
	if reader != null:
		reader.picture(game_match, _colors)
	for picture in 1200:
		var controls: Array[Controls] = []
		for i in 2:
			controls.append(bots[i].controls(game_match.board_of(i), game_match.hand_of(i), 1.0 / 60.0))
		game_match.step(1.0 / 60.0, controls)
		if reader != null:
			reader.picture(game_match, _colors)
	var out := "%f" % game_match.time_left_s
	for board in game_match.boards:
		for lie in board.lies:
			out += " %s %s %f %d" % [lie.state, lie.pos, lie.angle_deg, lie.layer]
		for hand in board.hands:
			out += " %s %d %d %f" % [hand.pointer, hand.held, hand.happenings, hand.held_s]
	return out


func test_the_match_is_the_same_with_and_without_the_hosts() -> void:
	_ear = Ear.new()
	var with := _play(Boards.two_teams(), HostsShape.new(_ear))
	var without := _play(Boards.two_teams(), null)
	eq(with, without, "the same")
	check(_ear.leads().has("man-it-fits"), "and pieces were placed and told")
