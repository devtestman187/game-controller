## The player of the hosts' lines: one voice at a time, the answer, what is dropped, the quiet rules, and when it is
## silent. Every recording is a tone, 1 s long unless a test says otherwise.
extends "res://tests/case.gd"

const Talk := preload("res://scripts/sound/hosts_talk.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")
const Loader := preload("res://tests/hosts_loader.gd")

## The step of the made-up time.
const STEP_S := 0.05
const LINES: Array[String] = ["man-a", "woman-b", "man-c", "man-d", "woman-e", "man-blue-f", "woman-blue-g"]

var _talk: Talk
var _loader: Loader
## What started, in order, and the made-up time of each.
var _said: Array[String] = []
var _at_s: Array[float] = []
var _now_s := 0.0
## The take numbers that exist.
var _takes: Array[int] = [1]


func _make(on := true, lengths: Dictionary[String, float] = {}) -> void:
	_talk = Talk.new()
	_loader = Loader.new()
	_loader.lengths = lengths
	_talk.takes.loader = _loader
	_talk.takes.exists = func(path: String) -> bool:
		return _takes.has(int(path.get_basename().get_slice("-", path.get_basename().get_slice_count("-") - 1)))
	tree.root.add_child(_talk)
	_talk.set_process(false)
	_talk.set_on(on)
	_talk.load_ahead(LINES)
	_talk.step(0.0)
	_talk.started.connect(func(slug: String) -> void:
		_said.append(slug)
		_at_s.append(_now_s))
	_said.clear()
	_at_s.clear()
	_now_s = 0.0


func unmount() -> void:
	super()
	if _talk != null:
		_talk.free()
		_talk = null


func _run(seconds: float) -> void:
	for i in roundi(seconds / STEP_S):
		_now_s += STEP_S
		_talk.step(STEP_S)


func _moment(words: String, rank := Moment.Rank.MINOR, color := Line.NO_COLOR) -> Moment:
	return Moment.new(Line.new(words, color), rank)


func _answered(lead: String, answer: String, rank := Moment.Rank.NEWS) -> Moment:
	var out := _moment(lead, rank)
	out.reply = func() -> Line: return Line.new(answer)
	return out


func _sounding() -> int:
	return _talk.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()


func test_a_line_s_slug_has_its_color_s_word() -> void:
	# Color number 3 is teal.
	eq(Line.new("man-{color}-wins", 3).slug(), "man-teal-wins", "slug")


func test_an_answer_follows_0_35_s_after_the_lead() -> void:
	_make()
	_talk.say(_answered("man-a", "woman-b"))
	eq(_said, ["man-a"] as Array[String], "at once")
	# The lead ends at 1.0 s, the answer is due at 1.35 s.
	_run(1.3)
	eq(_said, ["man-a"] as Array[String], "not yet")
	_run(0.1)
	eq(_said, ["man-a", "woman-b"] as Array[String], "answered")


func test_an_answer_that_is_not_true_any_more_is_left_out() -> void:
	_make()
	var holds := [true]
	var moment := _moment("man-a", Moment.Rank.NEWS)
	moment.reply = func() -> Line: return Line.new("woman-b") if holds[0] else null
	_talk.say(moment)
	_run(1.1)
	holds[0] = false
	_run(2.0)
	eq(_said, ["man-a"] as Array[String], "no answer")


func test_two_lines_never_sound_over_each_other() -> void:
	_make()
	_talk.say(_moment("man-a"))
	_talk.say(_moment("man-c", Moment.Rank.MUST))
	_run(0.5)
	eq([_said, _sounding()], [["man-a"] as Array[String], 1], "waits")
	_run(0.6)
	eq([_said, _sounding()], [["man-a", "man-c"] as Array[String], 1], "after it")


func test_a_line_more_than_1_s_late_is_dropped() -> void:
	_make(true, {"man-a": 0.9, "man-c": 1.2})
	_talk.say(_moment("man-a"))
	_talk.say(_moment("man-d", Moment.Rank.MUST))
	_run(2.5)
	eq(_said, ["man-a", "man-d"] as Array[String], "0.9 s late")
	_talk.say(_moment("man-c", Moment.Rank.MUST))
	_talk.say(_moment("woman-b", Moment.Rank.MUST))
	_run(3.0)
	eq(_said, ["man-a", "man-d", "man-c"] as Array[String], "1.2 s late")


func test_a_line_that_waited_and_is_not_true_any_more_is_left_out() -> void:
	_make(true, {"man-a": 0.5})
	var holds := [true]
	var second := _moment("man-c", Moment.Rank.MUST)
	second.still = func() -> bool: return holds[0]
	_talk.say(_moment("man-a"))
	_talk.say(second)
	holds[0] = false
	_run(2.0)
	eq(_said, ["man-a"] as Array[String], "stale")


func test_3_s_of_quiet_lie_between_two_exchanges() -> void:
	_make()
	_talk.say(_moment("man-a"))
	# It ends at 1.0 s, so the next lesser one may start at 4.0 s; said at 2.0 s that is too late.
	_run(2.0)
	_talk.say(_moment("man-c"))
	_run(1.5)
	eq(_said, ["man-a"] as Array[String], "too soon")
	# Said at 3.5 s it waits 0.5 s.
	_talk.say(_moment("man-d"))
	_run(1.0)
	eq(_said, ["man-a", "man-d"] as Array[String], "after the quiet")
	check(_at_s.size() == 2 and absf(_at_s[1] - 4.0) < 0.075, "at 4 s: %s" % [_at_s])


func test_the_count_the_last_lap_and_the_win_need_no_quiet() -> void:
	_make()
	_talk.say(_moment("man-a"))
	_run(1.2)
	_talk.say(_moment("man-c", Moment.Rank.MUST))
	eq(_said, ["man-a", "man-c"] as Array[String], "at once")


func test_they_talk_at_most_a_third_of_the_time() -> void:
	_make(true, {"man-a": 4.0})
	# 4 s at 0 and at 8 s: 8 s of the 10 that a 30 s stretch allows. A third one would make 12.
	_talk.say(_moment("man-a"))
	_run(8.0)
	_talk.say(_moment("man-a"))
	_run(8.0)
	_talk.say(_moment("man-a"))
	_run(2.0)
	eq(_said.size(), 2, "over a third")
	_talk.say(_moment("man-c", Moment.Rank.MUST))
	eq(_said.size(), 3, "the win is free")
	# At 40 s the first two are more than 30 s past.
	_run(22.0)
	_talk.say(_moment("man-a"))
	eq(_said.size(), 4, "again")


func test_a_more_important_moment_waits_and_takes_the_answer_s_place() -> void:
	_make()
	_talk.say(_answered("man-a", "woman-b"))
	_run(0.3)
	_talk.say(_moment("man-c", Moment.Rank.WIN))
	_run(0.3)
	eq(_said, ["man-a"] as Array[String], "the sentence goes on")
	_run(2.0)
	eq(_said, ["man-a", "man-c"] as Array[String], "no answer")


func test_a_waiting_moment_past_its_time_closes_no_exchange() -> void:
	_make()
	_talk.say(_answered("man-a", "woman-b"))
	var late := _moment("man-c", Moment.Rank.WIN)
	# The lead ends at 1.0 s, by when this one has waited twice its 0.5 s.
	late.late_s = 0.5
	_talk.say(late)
	_run(3.0)
	eq(_said, ["man-a", "woman-b"] as Array[String], "the answer, not the late news")


func test_a_lesser_moment_takes_no_waiting_one_s_place() -> void:
	_make()
	_talk.say(_moment("man-a"))
	_talk.say(_moment("man-c", Moment.Rank.WIN))
	_talk.say(_moment("man-d", Moment.Rank.MUST))
	_run(1.5)
	eq(_said, ["man-a", "man-c"] as Array[String], "the win")


func test_off_loads_nothing_and_says_nothing() -> void:
	_make(false)
	_talk.say(_moment("man-a", Moment.Rank.WIN))
	_run(1.0)
	eq([_loader.asked.size(), _said.size(), _sounding()], [0, 0, 0], "off")


func test_turned_off_in_a_sentence_it_stops() -> void:
	_make()
	_talk.say(_moment("man-a"))
	_talk.set_on(false)
	eq([_talk.talking(), _sounding()], [false, 0], "stopped")


func test_turned_off_the_loaded_recordings_are_let_go() -> void:
	_make()
	var kept: WeakRef = weakref(_talk.takes.take("man-a"))
	check(kept.get_ref() != null, "loaded")
	_talk.set_on(false)
	eq([kept.get_ref() == null, _talk.takes.take("man-a") == null], [true, true], "gone and not to be had")


func test_turned_on_again_they_load_as_before() -> void:
	_make()
	_talk.set_on(false)
	_talk.set_on(true)
	_talk.load_ahead(LINES)
	_talk.step(0.0)
	_talk.say(_moment("man-a"))
	# 7 lines of one take each, asked for twice.
	eq([_loader.asked.size(), _said], [14, ["man-a"] as Array[String]], "asked and said")


func test_a_recording_still_loading_when_turned_off_is_not_kept() -> void:
	_make(false)
	_loader.holding = true
	_talk.set_on(true)
	_talk.load_ahead(LINES)
	_talk.set_on(false)
	_loader.holding = false
	_talk.step(0.0)
	# Every load begun is taken, as the engine asks, and none stays. No call shows what is kept.
	eq([_loader.taken.size(), _talk.takes._streams.size()], [7, 0], "taken, kept")


func test_turned_on_while_still_loading_nothing_is_asked_twice() -> void:
	_make(false)
	_loader.holding = true
	_talk.set_on(true)
	_talk.load_ahead(LINES)
	_talk.set_on(false)
	_talk.set_on(true)
	_talk.load_ahead(LINES)
	_loader.holding = false
	_talk.step(0.0)
	_talk.say(_moment("man-a"))
	eq([_loader.asked.size(), _said], [7, ["man-a"] as Array[String]], "asked once and said")


func test_a_pause_stops_the_sentence_and_forgets_it() -> void:
	_make()
	_talk.say(_answered("man-a", "woman-b"))
	_talk.say(_moment("man-c", Moment.Rank.WIN))
	_talk.hold(true)
	eq([_talk.talking(), _sounding()], [false, 0], "stopped")
	_talk.say(_moment("man-d", Moment.Rank.WIN))
	eq(_said, ["man-a"] as Array[String], "none starts while held")
	_talk.hold(false)
	_run(3.0)
	eq(_said, ["man-a"] as Array[String], "nothing comes back")


func test_in_the_background_it_is_silent() -> void:
	_make()
	_talk.say(_answered("man-a", "woman-b"))
	_talk.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	eq([_talk.talking(), _sounding()], [false, 0], "stopped")
	_talk.say(_moment("man-c", Moment.Rank.WIN))
	_run(2.0)
	_talk.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_run(2.0)
	eq(_said, ["man-a"] as Array[String], "silent")


func test_colorblind_leaves_out_only_the_lines_that_name_a_color() -> void:
	_make()
	_talk.colorblind = true
	var win := _moment("man-{color}-f", Moment.Rank.WIN, 0)
	win.reply = func() -> Line: return Line.new("woman-b")
	_talk.say(win)
	_run(3.0)
	eq(_said, ["woman-b"] as Array[String], "the answer stays")
	var gravel := _moment("man-a", Moment.Rank.NEWS)
	gravel.reply = func() -> Line: return Line.new("woman-{color}-g", 0)
	# Past the quiet after the first exchange.
	_run(3.0)
	_talk.say(gravel)
	_run(3.0)
	eq(_said, ["woman-b", "man-a"] as Array[String], "the lead stays")


func test_a_line_without_a_recording_is_left_out() -> void:
	_takes = [] as Array[int]
	_make()
	_talk.say(_answered("man-a", "woman-b"))
	_run(3.0)
	eq([_said.size(), _loader.asked.size()], [0, 0], "nothing")


func test_the_takes_that_exist_take_turns() -> void:
	_takes = [1, 3]
	_make()
	for i in 6:
		_talk.say(_moment("man-a", Moment.Rank.WIN))
		_run(1.2)
	var files: Array[String] = []
	for path in _loader.asked:
		if path.get_file().begins_with("man-a-"):
			files.append(path.get_file())
	files.sort()
	eq(files, ["man-a-1.ogg", "man-a-3.ogg"] as Array[String], "asked")
	eq(_said.size(), 6, "each time")
	var takes := _talk.takes
	var last: AudioStream = takes.take("man-a")
	for i in 20:
		var next := takes.take("man-a")
		check(next != last, "not the same twice in a row at %d" % i)
		last = next


func test_music_goes_5_db_down_and_comes_back_in_0_5_s() -> void:
	_make()
	eq(_talk.music_duck_db(), 0.0, "quiet")
	_talk.say(_moment("man-a"))
	_run(0.5)
	eq(_talk.music_duck_db(), -5.0, "talking")
	# It ends at 1.0 s; a quarter of a second later half of the way back is done.
	_run(0.75)
	check(absf(_talk.music_duck_db() + 2.5) < 0.6, "coming back: %s" % _talk.music_duck_db())
	_run(0.5)
	eq(_talk.music_duck_db(), 0.0, "back")
