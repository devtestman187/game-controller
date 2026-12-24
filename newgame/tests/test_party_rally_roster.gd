## A host race told who plays: everyone in the roster has a car, phone here or not, and the points order the start.
extends "res://tests/join_case.gd"

const HostRace := preload("res://scripts/join/host_race.gd")
const Entry := preload("res://scripts/join/host_race_entry.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const SEED := 3
## Pictures of 100 ms: the 3 s countdown and 3 s of racing.
const PICTURES := 60

var race: HostRace


func _init() -> void:
	super()
	race = HostRace.new(func(_seat: int, _message: Message) -> bool: return true)


func _options() -> Options:
	var options := Options.new()
	options.laps = 1
	options.car_speed = 5.0
	return options


# Players 11 and 12 on seats 1 and 2: numbers that are no seats.
func _roster(points_11 := 0, points_12 := 0) -> Array[Entry]:
	return [Entry.new(11, 1, points_11), Entry.new(12, 2, points_12)]


func _ids() -> Array[String]:
	var out: Array[String] = []
	if race.session != null:
		for player in race.session.players:
			out.append(player.id)
	return out


func _spots(of_session: RaceSession) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if of_session != null:
		for car: RallyCar in of_session.sim.cars.values():
			out.append(Vector2(car.x, car.y))
	return out


# The same race run by the test itself, with the computer on the cars named as away.
func _reference(away: Array[String], held: Dictionary[String, Steer.Kind] = {}) -> RaceSession:
	var players: Array[RacePlayer] = [RacePlayer.new("s1", 0), RacePlayer.new("s2", 1)]
	var reference := RaceSession.new(_options(), SEED, players)
	for id in away:
		reference.set_away(id, true)
	for id: String in held:
		reference.set_input(id, held[id])
	for i in PICTURES:
		reference.run_for(0.1)
	return reference


func _run() -> void:
	for i in PICTURES:
		race.step(100)


func test_everyone_in_the_roster_gets_a_car_also_with_the_phone_away() -> void:
	race.joined(1, 11)
	eq(race.start(_options(), SEED, _roster()), true, "started")
	eq(_ids(), ["s1", "s2"] as Array[String], "the cars")
	eq([race.car_of(11), race.car_of(12)], ["s1", "s2"], "whose car is which")


func test_a_roster_starts_with_no_phone_here() -> void:
	eq(race.start(_options(), SEED, _roster()), true, "started")
	eq(_ids(), ["s1", "s2"] as Array[String], "the cars")


func test_a_phone_that_left_before_the_race_still_gets_a_car_the_stand_in_drives() -> void:
	race.joined(1, 11)
	race.joined(2, 12)
	race.gone(2)
	race.start(_options(), SEED, _roster())
	_run()
	eq(_spots(race.session), _spots(_reference(["s2"])), "the computer drives seat 2")


func test_coming_back_by_the_same_number_gives_that_car_on_any_seat() -> void:
	race.joined(1, 11)
	race.start(_options(), SEED, _roster())
	race.joined(3, 12)
	for i in PICTURES:
		race.input(3, 1.0)
		race.step(100)
	var held: Dictionary[String, Steer.Kind] = {"s2": Steer.Kind.RIGHT}
	eq(_spots(race.session), _spots(_reference([], held)), "player 12 steers their car from seat 3")


# On loop_b one car takes each row, and the car further along is in front.
func _progress(id: String) -> float:
	if race.session == null or not race.session.sim.cars.has(id):
		return 0.0
	var car: RallyCar = race.session.sim.cars[id]
	return car.race_distance(race.session.sim.track)


func test_more_points_start_in_front() -> void:
	race.start(_options(), SEED, _roster(0, 5))
	check(_progress("s2") > _progress("s1"), "seat 2 with 5 points is in front")
	race.stop()
	race.start(_options(), SEED, _roster(5, 0))
	check(_progress("s1") > _progress("s2"), "seat 1 with 5 points is in front")


func test_five_in_a_roster_start_nothing() -> void:
	var roster: Array[Entry] = []
	for seat: int in [1, 2, 3, 4]:
		roster.append(Entry.new(seat + 10, seat, 0))
	eq(race.start(_options(), SEED, roster), true, "four are the track's cars")
	var running := race.session
	race.step(100)
	roster.append(Entry.new(15, 5, 0))
	eq(race.start(_options(), SEED, roster), false, "five")
	check(race.session == running, "the race before stays")
