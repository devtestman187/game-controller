## What the cars' back wheels throw: bits of a few kinds, each in its own pool and at its own rate, by the race's time,
## so that a pause freezes them. The pools are made before the race and serve all cars. Dirt and drift are two of these;
## they say what each car throws (_throw_car) and what else goes by the same clock (_beside).
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Vehicle := preload("res://scripts/vehicles/vehicle.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Pool := preload("res://scripts/race/race_dirt_pool.gd")

## A late picture makes up no more than this much.
const CATCH_UP_S := 0.1


## How one kind is thrown. Each pair of numbers is the least and the most; ways are in the car's units a second.
class Throw extends RefCounted:
	var pool: Pool
	var every_s: float
	## How far ahead of the wheel's hind edge it comes off, in the car's units (vehicle.gd behind()).
	var short_units: float
	var side: Array[float]
	var up: Array[float]
	var back: Array[float]
	## The size, in the car's units.
	var size: Array[float]
	## Turned about the upright, each bit another way.
	var turned := false
	## Each bit flies out to its own wheel's side.
	var outward := false


var _pools: Array[Pool] = []
## The cars' ids and bodies, and the cars of the race being shown, all in one order.
var _ids: Array[String] = []
var _bodies: Array[Node3D] = []
var _cars: Array[RallyCar] = []
var _race: RaceSession
## By car, in the bodies' order: 1 while it throws something.
var _throwing := PackedByteArray()

var _last_s := -INF
## Time since the race ended, when its own clock stands: what is out still goes.
var _over_s := 0.0
## Everything thrown so far: it chooses the wheel and spreads the values.
var _thrown := 0


func _init(bodies: Dictionary[String, Node3D]) -> void:
	_ids = bodies.keys()
	_bodies = bodies.values()
	_cars.resize(bodies.size())
	_throwing.resize(bodies.size())


## A new race: nothing is out.
func clear() -> void:
	_throwing.fill(0)
	_race = null
	_cars.fill(null)
	for pool in _pools:
		pool.clear()
	_last_s = -INF
	_over_s = 0.0


## One picture, after the cars are placed; `step_s` counts only once the race is over.
func update(session: RaceSession, step_s: float) -> void:
	if session != _race:
		_take_up(session)
	var now := session.blend.time_s(session.sim, session.draw_share())
	if session.sim.race_over():
		_over_s += step_s
		now += _over_s
	# At the same time as the picture before, nothing new is thrown.
	elif now > _last_s:
		_throw_all(now)
	_beside(session, now)
	_last_s = now
	for pool in _pools:
		pool.draw(now)


# A car that throws nothing is asked only whether it still does not; once, as it stops, what it left behind is ended.
func _throw_all(now: float) -> void:
	for at in _cars.size():
		var car := _cars[at]
		if car == null:
			continue
		if _throws(car):
			_throwing[at] = 1
			_throw_car(at, car, _bodies[at], now)
		elif _throwing[at] == 1:
			_throwing[at] = 0
			_stop_car(at, _bodies[at], now)


# The race's cars in the bodies' order, looked up once; null for a body whose car is not in it.
func _take_up(session: RaceSession) -> void:
	_race = session
	for at in _ids.size():
		_cars[at] = session.sim.cars.get(_ids[at])


## Whether that car throws or leaves anything behind just now.
func _throws(_car: RallyCar) -> bool:
	return false


## What the car at this place among the bodies, which throws something, throws and leaves behind by `now`.
func _throw_car(_at: int, _car: RallyCar, _body: Node3D, _now: float) -> void:
	pass


## The car at this place has stopped throwing.
func _stop_car(_at: int, _body: Node3D, _now: float) -> void:
	pass


## What else goes by the same clock.
func _beside(_session: RaceSession, _now: float) -> void:
	pass


# Throws what is due by `now` and returns when the next one is; `due` is under 0 for a car that only starts to.
func _throw(what: Throw, body: Node3D, due: float, now: float) -> float:
	var next := now if due < 0.0 else maxf(due, now - CATCH_UP_S)
	if next > now:
		return next
	var vehicle: Vehicle = body.get_meta(Vehicle.META)
	var basis := body.transform.basis
	var car_scale := basis.get_scale().x
	while next <= now:
		_thrown += 1
		# One back wheel and then the other.
		var wheel := _thrown % 2
		var aside := lerpf(what.side[0], what.side[1], Pool.spread(_thrown, 0.618))
		if what.outward and wheel == 0:
			aside = -aside
		var way := basis * Vector3(aside, lerpf(what.up[0], what.up[1], Pool.spread(_thrown, 0.755)),
			lerpf(what.back[0], what.back[1], Pool.spread(_thrown, 0.57)))
		var size := lerpf(what.size[0], what.size[1], Pool.spread(_thrown, 0.414)) * car_scale
		var turn := Basis(Vector3.UP, TAU * Pool.spread(_thrown, 0.303)) if what.turned else Basis.IDENTITY
		what.pool.add(body.transform * vehicle.behind(wheel, what.short_units), way, turn.scaled(Vector3.ONE * size), next)
		next += what.every_s
	return next


# A pool with places for `room` bits, drawn with the others.
func _pool(kit: Kit, parent: Node, mesh: Mesh, kind: Pool.Kind, room: int) -> Pool:
	var none: Array[Transform3D] = []
	var pool := Pool.new(kit.multi(mesh, kind.node_name, none, false, parent), kind, room)
	_pools.append(pool)
	return pool


# When each car's next bit is due, before a race.
func _none_due() -> PackedFloat64Array:
	var out := PackedFloat64Array()
	out.resize(_bodies.size())
	out.fill(-1.0)
	return out
