## When an engine's volume and pitch are written: only once they have moved by more than an ear tells, which is about
## 0.3% of a pitch (5 cents) and well over 0.25 dB of a loudness. The dog's car: revs 0.36, 0.5061, 0.7114 and 1.0 at the
## places 0, 1/3, 2/3 and 1, none of these loops turned down.
extends "res://tests/case.gd"

const Engines := preload("res://scripts/sound/engine_sounds.gd")
const Racer := preload("res://scripts/sound/engine_racer.gd")
const NamedLoader := preload("res://tests/test_engines.gd").NamedLoader

const STEP_S := 1.0 / 60.0
## One engine at -9 dB.
const ONE_ENGINE := 0.354813
const REVS: Array[float] = [0.36, 0.5061, 0.7114, 1.0]
const EASE_S := 0.12
## A volume and a pitch nobody would write.
const MARK_VOLUME := 0.123
const MARK_PITCH := 3.0

var _engines: Engines
var _racers: Array[Racer] = []


func _make(share: float) -> void:
	_engines = Engines.new()
	_engines.loader = NamedLoader.new()
	tree.root.add_child(_engines)
	_engines.set_process(false)
	_engines.set_volume(60)
	_engines.load_ahead()
	_engines.step(0.0)
	_racers = [Racer.new("p0", "dog")]
	_racers[0].share = share
	_picture(0.0)
	_picture(0.0)


func unmount() -> void:
	super()
	if _engines != null:
		_engines.free()
		_engines = null


func _picture(step_s := STEP_S) -> void:
	_engines.follow(_racers, false, false)
	_engines.step(step_s)


func _mark() -> void:
	for node in _engines.sounding("p0"):
		node.volume_linear = MARK_VOLUME
		node.pitch_scale = MARK_PITCH


## How many of the car's loops have been written since _mark().
func _written() -> int:
	var out := 0
	for node in _engines.sounding("p0"):
		out += int(absf(node.volume_linear - MARK_VOLUME) > 0.001 or absf(node.pitch_scale - MARK_PITCH) > 0.001)
	return out


func test_nothing_is_written_while_a_car_keeps_its_speed() -> void:
	_make(0.5)
	eq(_engines.sounding("p0").size(), 2, "loops")
	_mark()
	for i in 60:
		_picture()
	eq(_written(), 0, "loops written in a second")


# Between two steps the revs rise by 1.0220 to 1.0217 times e for each whole place: 0.001 of a place is 0.1% of the
# pitch, 0.004 is 0.4%. Both loops are written together, or they would run apart.
func test_a_pitch_is_written_from_0_3_percent_on() -> void:
	_make(0.5)
	_mark()
	_racers[0].share = 0.501
	_picture(5.0)
	eq(_written(), 0, "0.1% higher")
	_racers[0].share = 0.504
	_picture(5.0)
	eq(_written(), 2, "0.4% higher")


# The hosts' talk turns the engines down, by any share of its decibels.
func test_a_loudness_is_written_from_a_quarter_db_on() -> void:
	_make(0.5)
	_mark()
	var under_db: float = preload("res://scripts/sound/effects_list.gd").EFFECTS_UNDER_TALK_DB
	_engines.under_talk(0.18 / absf(under_db))
	_picture()
	eq(_written(), 0, "0.18 dB lower")
	_engines.under_talk(0.36 / absf(under_db))
	_picture()
	eq(_written(), 2, "0.36 dB lower")


# The place eases to its target in 0.12 s. What is heard is never further from it than the limit: 0.3% of the pitch, and
# for a loop's loudness 0.003 / 1.022 of a place, 3 steps a place, a quarter turn a step: 0.014 of a whole engine.
func test_through_every_speed_it_stays_within_the_limits() -> void:
	_make(0.0)
	var place := 0.0
	var seen := 0
	for picture in 600:
		_racers[0].share = 0.5 - 0.5 * cos(picture * 0.02)
		place += (_racers[0].share - place) * (1.0 - exp(-STEP_S / EASE_S))
		_picture()
		var step := mini(floori(place * 3.0), 2)
		var part := place * 3.0 - step
		var revs := REVS[step] * pow(REVS[step + 1] / REVS[step], part)
		for node in _engines.sounding("p0"):
			var loop := String(node.stream.resource_name).right(1).to_int() - 1
			check(absf(node.pitch_scale * REVS[loop] / revs - 1.0) < 0.0032, "picture %d: pitch of loop %d" % [picture, loop])
			var near := 1.0 - absf(place * 3.0 - loop)
			check(absf(node.volume_linear / ONE_ENGINE - sin(maxf(near, 0.0) * PI / 2.0)) < 0.015,
				"picture %d: loudness of loop %d" % [picture, loop])
			seen += 1
	check(seen > 900, "loops heard: %d" % seen)


# A loop that was not there when it was needed is heard as soon as it has come, at the same speed.
func test_a_loop_that_comes_late_is_heard_at_a_steady_speed() -> void:
	_engines = Engines.new()
	_engines.loader = NamedLoader.new()
	tree.root.add_child(_engines)
	_engines.set_process(false)
	_engines.set_volume(60)
	_racers = [Racer.new("p0", "dog")]
	_racers[0].share = 1.0
	for i in 3:
		_picture()
	eq(_engines.sounding("p0").size(), 0, "no loop yet")
	_engines.load_ahead()
	for i in 30:
		_picture()
	eq(_engines.sounding("p0").size(), 1, "the cruising loop")
