## The end of a Rally through the player of the lines: "What a race!" for a second car home within 1.5 s of the winner,
## also where it arrives after "X wins!" has ended. The race is made by hand: teal (p0) and purple (p1). Every recording
## is a tone of 1 s, so the answer is due 1.35 s after the winner is home.
extends "res://tests/case.gd"

const Talk := preload("res://scripts/sound/hosts_talk.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")
const Loader := preload("res://tests/hosts_loader.gd")
const Rally := preload("res://scripts/party/screens/hosts_rally.gd")
const Race := preload("res://tests/hosts_race.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")

const STEP_S := 0.05
const WINNER_HOME_S := 60.0
const WINS := "man-teal-wins"
const WHAT_A_RACE := "woman-what-a-race"

var _talk: Talk
var _rally: Rally
var _race: Race
var _said: Array[String] = []


# The winner has just come home.
func _make() -> void:
	_talk = Talk.new()
	_talk.takes.loader = Loader.new()
	_talk.takes.exists = func(path: String) -> bool: return path.ends_with("-1.ogg")
	tree.root.add_child(_talk)
	_talk.set_process(false)
	_talk.set_on(true)
	var slugs: Array[String] = Rally.slugs()
	slugs.append("man-go")
	_talk.load_ahead(slugs)
	_talk.step(0.0)
	_rally = Rally.new(_talk)
	_race = Race.new(3, [RacePlayer.new("p0", 3), RacePlayer.new("p1", 2)] as Array[RacePlayer])
	_race.sim.race_time_s = 10.0
	_race.place_at("p0", 6.0)
	_race.place_at("p1", 2.0)
	_rally.picture(_race, 0)
	_said.clear()
	_talk.started.connect(func(slug: String) -> void: _said.append(slug))
	_race.sim.race_time_s = WINNER_HOME_S
	_race.finish("p0", WINNER_HOME_S)
	_rally.picture(_race, 0)


func unmount() -> void:
	super()
	if _talk != null:
		_talk.free()
		_talk = null


func _run(seconds: float) -> void:
	for i in roundi(seconds / STEP_S):
		_race.sim.race_time_s += STEP_S
		_rally.picture(_race, 0)
		_talk.step(STEP_S)


# The second car comes home this long after the winner.
func _second_home(after_s: float) -> void:
	_run(after_s - STEP_S)
	_race.sim.race_time_s = WINNER_HOME_S + after_s
	_race.finish("p1", WINNER_HOME_S + after_s)
	_rally.picture(_race, 0)
	_talk.step(STEP_S)
	_run(1.0)


# A free line, which starts at once only where no exchange is still running.
func _say_go() -> void:
	_talk.say(Moment.new(Line.new("man-go"), Moment.Rank.MUST))


func test_a_second_car_home_after_the_winner_s_line_but_within_1_5_s_is_what_a_race() -> void:
	for after_s: float in [1.4, 1.5]:
		_make()
		_second_home(after_s)
		eq(_said, [WINS, WHAT_A_RACE] as Array[String], "home %s s after" % after_s)
		_talk.free()
		_talk = null


func test_the_answer_waits_no_longer_than_1_5_s_after_the_winner() -> void:
	_make()
	_run(1.55)
	_say_go()
	eq(_said, [WINS, "man-go"] as Array[String], "the exchange is over")
	_second_home(0.5)
	eq(_said, [WINS, "man-go"] as Array[String], "and no answer comes later")


func test_a_race_that_is_over_keeps_no_answer_waiting() -> void:
	_make()
	_run(1.2)
	# Its time stands still from here on.
	_race.sim.phase = RallySim.Phase.FINISHED
	for i in 10:
		_talk.step(STEP_S)
	_say_go()
	eq(_said, [WINS, "man-go"] as Array[String], "the exchange is over")
