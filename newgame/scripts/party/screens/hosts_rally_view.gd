## The race as the hosts see it in one picture: who is where, how far apart, and the lines that name a car. It only
## reads the race.
extends RefCounted

const Line := preload("res://scripts/sound/hosts_line.gd")
const Words := preload("res://scripts/party/screens/hosts_rally_words.gd")
const Said := preload("res://scripts/party/screens/hosts_rally_said.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Cars := preload("res://scripts/race/race_cars.gd")

## "Half a second behind" is said from CLOSE_LEAST_S to CLOSE_MOST_S.
const CLOSE_LEAST_S := 0.2
const CLOSE_MOST_S := 0.9
## A car slower than this is not divided by.
const LEAST_SPEED := 0.5

var session: RaceSession
## By car id: its color number.
var colors: Dictionary[String, int] = {}
## Car ids from first to last as of the last rank(), written over each time.
var order: Array[String] = []


func _init(of_race: RaceSession) -> void:
	session = of_race
	var ids: Array[String] = []
	ids.assign(session.sim.cars.keys())
	for look in Cars.looks_for(ids, session.players):
		colors[look.id] = look.color
	order.assign(ids)


func rank() -> void:
	for id: String in colors:
		order[session.step_place_of(id) - 1] = id


func now() -> float:
	return session.sim.race_time_s


func car(id: String) -> RallyCar:
	return session.sim.cars[id]


func distance(id: String) -> float:
	return car(id).race_distance(session.sim.track)


func line(words: String, id: String) -> Line:
	return Line.new(words, colors[id])


## The time behind first of the second car, below 0 while it is not known.
func second_gap_s() -> float:
	return session.times_of(order[1]).gap_s


## Somebody is near enough behind the leader to be "only half a second behind".
func close_behind() -> bool:
	var gap_s := second_gap_s()
	return gap_s >= CLOSE_LEAST_S and gap_s <= CLOSE_MOST_S


## How long the leader takes to be this many tiles from the start, laps counted.
func seconds_to(tiles: float) -> float:
	return (tiles - distance(order[0])) / maxf(car(order[0]).speed, LEAST_SPEED)


## Her "but look out" for that second car, if it is still so.
func look_out(leader: String, second: String, said: Said) -> Line:
	rank()
	var out := line(Words.HALF_BEHIND, second)
	var holds := close_behind() and order[0] == leader and order[1] == second
	return out if holds and said.fresh(out, now()) else null
