## Fewer sounds at once: a shared picture with two or more people has its bolts and boosts further apart, every drift
## waits a moment for its sound and rests after it, and the boost that bolts earn is heard. The files are made tones of 1 s.
extends "res://tests/case.gd"

const Effects := preload("res://tests/test_effects.gd")
const Player := preload("res://scripts/sound/effects_player.gd")
const RaceSounds := preload("res://scripts/party/screens/race_sounds_gate.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceOptions := preload("res://scripts/race/race_options.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")


func _player() -> Player:
	var out := Player.new()
	out.loader = Effects.FakeLoader.new()
	tree.root.add_child(out)
	out.set_process(false)
	out.set_volume(60)
	out.load_ahead()
	out.step(0.0)
	return out


func _end(player: Player) -> void:
	tree.root.remove_child(player)
	player.free()


func _on(player: Player, kind: StringName) -> int:
	return player.sounding(kind).size()


## How many of `kind` sound after one, `gap_s` and a second one.
func _two_after(player: Player, kind: StringName, gap_s: float) -> int:
	player.cut_short()
	player.step(2.0)
	player.play(kind)
	player.step(gap_s)
	player.play(kind)
	return _on(player, kind)


func test_in_a_crowd_bolts_start_once_in_350_ms_and_boosts_once_in_500_ms() -> void:
	var player := _player()
	player.crowd(true)
	eq([_two_after(player, &"bolt", 0.34), _two_after(player, &"bolt", 0.36)], [1, 2], "bolt")
	eq([_two_after(player, &"boost", 0.49), _two_after(player, &"boost", 0.51)], [1, 2], "boost")
	player.crowd(false)
	eq([_two_after(player, &"bolt", 0.09), _two_after(player, &"boost", 0.16)], [2, 2], "alone, as before")
	_end(player)


# The bolt's -14 dB and 4 under it; the boost keeps its -10.
func test_in_a_crowd_a_bolt_is_4_db_lower() -> void:
	var player := _player()
	player.crowd(true)
	player.play(&"bolt")
	player.play(&"boost")
	var bolt := player.sounding(&"bolt")
	var boost := player.sounding(&"boost")
	check(not bolt.is_empty() and absf(bolt[0].volume_db + 18.0) < 0.01, "bolt")
	check(not boost.is_empty() and absf(boost[0].volume_db + 10.0) < 0.01, "boost")
	_end(player)


## What a car's drift sounds after `held_s` of it.
func _tires_after(player: Player, car: String, held_s: float) -> int:
	player.drift(car, true)
	player.step(held_s)
	player.drift(car, true)
	return _on(player, &"tire")


func test_a_drift_holds_for_150_ms_before_it_sounds() -> void:
	var player := _player()
	eq(_tires_after(player, "a", 0.14), 0, "after 0.14 s")
	# Let go and taken up again: the 0.15 s start over.
	player.drift("a", false)
	eq(_tires_after(player, "a", 0.14), 0, "a new drift")
	player.step(0.02)
	player.drift("a", true)
	eq(_on(player, &"tire"), 1, "after 0.16 s")
	_end(player)


# Counted from the moment the last sound began to fade, and for that car only.
func test_a_car_s_tires_rest_600_ms() -> void:
	var player := _player()
	_tires_after(player, "a", 0.15)
	player.drift("a", false)
	player.step(0.2)
	player.drift("a", true)
	player.drift("b", true)
	player.step(0.39)
	player.drift("a", true)
	player.drift("b", true)
	eq(_on(player, &"tire"), 1, "0.59 s after: the other car alone")
	player.step(0.02)
	player.drift("a", true)
	eq(_on(player, &"tire"), 2, "0.61 s after")
	_end(player)


func _session(people: int) -> RaceSession:
	var players: Array[RacePlayer] = []
	for i in people:
		players.append(RacePlayer.new("p%d" % i, i))
	return RaceSession.new(RaceOptions.new(), 5, players)


## The level of a bolt as a race of `people` is seen, the whole track or one's own car.
func _bolt_db(people: int, for_one: bool) -> float:
	var player := _player()
	var race := RaceSounds.new(player)
	race.picture(_session(people), for_one, 0)
	player.step(1.0)
	player.play(&"bolt")
	var bolt := player.sounding(&"bolt")
	var out := 0.0 if bolt.is_empty() else bolt[0].volume_db
	race.leave()
	_end(player)
	return snappedf(out, 0.1)


func test_only_a_shared_picture_of_two_or_more_people_is_a_crowd() -> void:
	eq([_bolt_db(1, false), _bolt_db(2, false), _bolt_db(2, true)], [-14.0, -18.0, -14.0], "one, two, own car")


# Three bolts earn a boost, which the rules tell of no more than of a bolt.
func test_the_boost_that_bolts_earn_is_heard() -> void:
	var player := _player()
	var told: Array[String] = []
	player.started.connect(func(kind: StringName, _path: String) -> void: told.append(String(kind)))
	var race := RaceSounds.new(player)
	var session := _session(1)
	var car: RallyCar = session.sim.cars["p0"]
	car.bolts = 1
	race.picture(session, false, 0)
	var heard: Array[int] = []
	for bolts: int in [2, 3, 4, 5, 6]:
		player.step(1.1)
		told.clear()
		car.bolts = bolts
		race.picture(session, false, 0)
		heard.append(told.count("boost"))
	eq(heard, [0, 1, 0, 0, 1] as Array[int], "at 3 and 6")
	_end(player)
