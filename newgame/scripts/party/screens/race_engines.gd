## Tells the engines of a race, each picture: whose car goes how fast, and who is done. It only reads the race. The
## computer's own cars have no engine.
extends RefCounted

const Engines := preload("res://scripts/sound/engine_sounds.gd")
const Racer := preload("res://scripts/sound/engine_racer.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

var engines: Engines

var _session: RaceSession
## The session's players in their order; a list of its own for each race taken up.
var _racers: Array[Racer] = []
## Their cars, in the same order.
var _cars: Array[RallyCar] = []


func _init(told: Engines) -> void:
	engines = told


## One picture of a race; any number of times in one is the same. `for_one`: the screen shows one player's own car,
## the first. `resume_left_ms`: what is left of the count that holds the race after a pause.
func follow(session: RaceSession, for_one: bool, resume_left_ms: int, paused: bool) -> void:
	if session != _session:
		_session = session
		_racers = []
		_cars.clear()
		for player in session.players:
			_racers.append(Racer.new(player.id, player.animal))
			_cars.append(session.sim.cars[player.id])
	var over := session.race_over()
	for i in _racers.size():
		var racer := _racers[i]
		var car := _cars[i]
		racer.share = car.speed / car.cruise
		racer.done = car.finished or over
		racer.elsewhere = for_one and i > 0
	engines.follow(_racers, resume_left_ms > 0 or session.countdown_left_s() > 0.0, paused)


## No race is on the screen: the engines fade.
func leave() -> void:
	_session = null
	_cars.clear()
	engines.leave()


func stop_all() -> void:
	_session = null
	_cars.clear()
	engines.stop_all()
