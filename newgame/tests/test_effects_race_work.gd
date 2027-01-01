## The race's reader tells the sounds' player of a drift or of gravel while it lasts and once as it ends, and of nothing
## while the cars only drive.
extends "res://tests/case.gd"

const RaceSounds := preload("res://scripts/party/screens/race_sounds_gate.gd")
const Player := preload("res://scripts/sound/effects_player.gd")
const Same := preload("res://tests/test_race_thrown_same.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const Steer := preload("res://scripts/rally/steer.gd")


class CountedPlayer extends Player:
	## Each telling as "car on" or "gravel on".
	var told: Array[String] = []

	func drift(car: String, on: bool) -> void:
		told.append("%s %s" % [car, on])

	func gravel(on: bool) -> void:
		told.append("gravel %s" % on)


var _player: CountedPlayer
var _race: RaceSession
var _sounds: RaceSounds


func _make() -> void:
	_player = CountedPlayer.new()
	_race = Same.session()
	_race.sim.phase = RallySim.Phase.RACING
	_sounds = RaceSounds.new(_player)
	_sounds.picture(_race, false, 0)
	_player.told.clear()


func unmount() -> void:
	super()
	if _player != null:
		_player.free()
		_player = null


func _pictures(count: int) -> Array[String]:
	_player.told.clear()
	for i in count:
		_sounds.picture(_race, false, 0)
	return _player.told


func test_cars_that_only_drive_tell_nothing() -> void:
	_make()
	eq(_pictures(30), [] as Array[String], "30 pictures")


func test_a_drift_is_told_in_every_picture_and_its_end_once() -> void:
	_make()
	_race.sim.cars["p2"]._drift_dir = Steer.Kind.LEFT
	eq(_pictures(2), ["p2 true", "p2 true"] as Array[String], "drifting")
	_race.sim.cars["p2"]._drift_dir = Steer.Kind.NONE
	eq(_pictures(3), ["p2 false"] as Array[String], "after it")


func test_the_gravel_is_told_in_every_picture_and_its_end_once() -> void:
	_make()
	var car := _race.sim.cars["p1"]
	car.speed = car.cruise
	car.edges.grass_side = 1.0
	eq(_pictures(2), ["gravel true", "gravel true"] as Array[String], "on it")
	car.edges.grass_side = 0.0
	eq(_pictures(3), ["gravel false"] as Array[String], "after it")


# A new race knows nothing of what sounds still: its first picture ends it all, for each car once.
func test_a_drift_in_the_next_race_is_told_anew() -> void:
	_make()
	_race.sim.cars["p2"]._drift_dir = Steer.Kind.LEFT
	_pictures(1)
	_race = Same.session()
	_race.sim.phase = RallySim.Phase.RACING
	eq(_pictures(2), ["p0 false", "p1 false", "p2 false", "p3 false", "gravel false"] as Array[String], "told once")
	_race.sim.cars["p2"]._drift_dir = Steer.Kind.LEFT
	eq(_pictures(1), ["p2 true"] as Array[String], "a drift there")
