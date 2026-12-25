## Base of the host's party race tests: a host race that writes what it sends into `sent`, and the helpers the cars
## and the phones tests share. The reference race the tests compare against is a RaceSession they drive themselves.
extends "res://tests/join_case.gd"

const HostRace := preload("res://scripts/join/host_race.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const SEED := 3
## The 3 s countdown in pictures of 100 ms, which is all the catch-up a race makes.
const COUNTDOWN_PICTURES := 30

var race: HostRace
## What was sent, as [time ms, seat, encoded message].
var sent: Array[Array] = []
## Seats whose link is backed up, and the tries made on them.
var blocked: Array[int] = []
var tries := 0
var now := 0


func _init() -> void:
	super()
	race = HostRace.new(_take)


func _take(seat: int, message: Message) -> bool:
	if blocked.has(seat):
		tries += 1
		return false
	sent.append([now, seat, Codec.encode(message)])
	return true


func _join(seats: Array[int]) -> void:
	for seat in seats:
		race.joined(seat, seat)


func _picture(delta_ms: int, count := 1) -> void:
	for i in count:
		now += delta_ms
		race.step(delta_ms)


func _short() -> Options:
	var options := Options.new()
	options.laps = 1
	options.car_speed = 5.0
	return options


func _ids() -> Array[String]:
	var out: Array[String] = []
	for player in race.session.players:
		out.append(player.id)
	return out


func _spots(of_session: RaceSession) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for car: RallyCar in of_session.sim.cars.values():
		out.append(Vector2(car.x, car.y))
	return out


# A race of the same seed and players that the test drives itself.
func _reference(options: Options = null) -> RaceSession:
	var players: Array[RacePlayer] = [RacePlayer.new("s1", 0), RacePlayer.new("s2", 1)]
	return RaceSession.new(options if options != null else _short(), SEED, players)


# Two phones, the race started and past Go, and a reference run the same way.
func _racing() -> RaceSession:
	_join([1, 2])
	race.start(_short(), SEED)
	var reference := _reference()
	for i in COUNTDOWN_PICTURES:
		_picture(100)
		reference.run_for(0.1)
	eq(_spots(race.session), _spots(reference), "level at Go")
	return reference


func _to(seat: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in sent:
		if entry[1] == seat:
			var data: Dictionary = JSON.parse_string(entry[2])
			data["at"] = entry[0]
			out.append(data)
	return out


func _last(seat: int) -> Dictionary:
	var all := _to(seat)
	return all.back() if not all.is_empty() else {}
