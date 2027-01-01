## How often the hosts read a race: at 60 pictures a second every third one, since nobody hears a twentieth of a second
## in what they say; but what happens in a picture is told in that picture. Two cars, teal (p0) ahead of purple (p1).
extends "res://tests/case.gd"

const Rally := preload("res://scripts/party/screens/hosts_rally.gd")
const Ear := preload("res://tests/hosts_ear.gd")
const Race := preload("res://tests/hosts_race.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")

const PICTURE_S := 1.0 / 60.0


class CountedRace extends Race:
	var asked := 0

	func step_place_of(id: String) -> int:
		asked += 1
		return super(id)


var _ear: Ear
var _rally: Rally
var _race: CountedRace


func _make() -> void:
	_ear = Ear.new()
	_rally = Rally.new(_ear)
	_race = CountedRace.new(3, [RacePlayer.new("p0", 3), RacePlayer.new("p1", 2)] as Array[RacePlayer])
	_race.place_at("p0", 6.0)
	_race.place_at("p1", 2.0)
	_race.sim.race_time_s = 10.0
	_rally.picture(_race, 0)
	_ear.told.clear()
	_race.asked = 0


func unmount() -> void:
	super()
	if _ear != null:
		_ear.free()
		_ear = null


func _next_picture() -> void:
	_race.sim.race_time_s += PICTURE_S
	_rally.picture(_race, 0)


# 60 pictures, every third one: 20 times the places of two cars.
func test_the_race_is_read_every_third_picture_at_60_a_second() -> void:
	_make()
	for i in 60:
		_next_picture()
	eq(_race.asked, 40, "places asked for in a second")


func test_a_bump_is_told_in_its_own_picture() -> void:
	_make()
	_next_picture()
	_rally.hear([RallySimEvent.new("p0", RallyCar.Event.WALL_BUMP)] as Array[RallySimEvent])
	_next_picture()
	eq(_ear.told.size(), 1, "told")


func test_the_winner_is_told_in_the_picture_they_come_home() -> void:
	_make()
	_next_picture()
	_race.finish("p0", _race.sim.race_time_s + PICTURE_S)
	_next_picture()
	eq(_ear.told.size(), 1, "told")
