## The dirt of the cars that are slow from grass: clods and dust from the back wheels, and wheel marks on the grass that
## fade. It goes by the race's time, so a pause freezes it. Three fixed pools, made before the race, serve all cars.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Vehicle := preload("res://scripts/vehicles/vehicle.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Pool := preload("res://scripts/race/race_dirt_pool.gd")
const Meshes := preload("res://scripts/race/race_dirt_meshes.gd")
const Leaves := preload("res://scripts/race/race_leaves.gd")

## Places in each pool for one car: what its rate keeps out, and some to spare.
const CLODS_A_CAR := 16
const DUST_A_CAR := 12
## A mark's life at the grass's speed takes about 35 places; a fast car's setting about twice that.
const MARKS_A_CAR := 80
const CLOD_EVERY_S := 1.0 / 24.0
const DUST_EVERY_S := 1.0 / 12.0
## A late picture makes up no more than this much dirt.
const CATCH_UP_S := 0.1
const CLOD_LIFE_S := 0.5
const DUST_LIFE_S := 0.7
const MARK_LIFE_S := 3.0
## Large enough to read on the big screen seen at half its size.
const CLOD_SIZE_UNITS := Vector2(0.26, 0.44)
const DUST_SIZE_UNITS := 1.1
const DUST_ALPHA := 0.7
const MARK_ALPHA := 0.7
const MARK_WIDE_UNITS := 0.42
const MARK_EVERY_UNITS := 0.5
## Over the earth and its specks, and under the road, which hides what a wheel on it would leave.
const MARK_UP := 0.03
## A little longer than the way, so that the pieces join.
const MARK_LAP := 1.15
## A wheel that moved farther than this in one picture was put there, and leaves no mark on the way.
const LEAP_UNITS := 2.0
## A car has two rear wheels, whatever it is (vehicle.gd).
const BACK_WHEELS := 2
## Clods and dust come off this far short of a rear wheel's hind edge, in the car's units (vehicle.gd behind()).
const THROWN_SHORT := 0.25

var clods: MultiMeshInstance3D
var dust: MultiMeshInstance3D
var marks: MultiMeshInstance3D
## The hedge's leaves go by the same clock as the dirt.
var leaves: Leaves

var _pools: Array[Pool] = []
var _bodies: Dictionary[String, Node3D]
## By car, in the bodies' order: when the next clod and dust are due, -1 while the car throws none.
var _clod_due := PackedFloat64Array()
var _dust_due := PackedFloat64Array()
## By car and back wheel: where the mark so far ends, and whether there is one.
var _ends := PackedVector3Array()
var _marking := PackedByteArray()
var _last_s := -INF
## Time since the race ended, when its own clock stands: what is out still goes.
var _over_s := 0.0
var _thrown := 0


func _init(kit: Kit, parent: Node, bodies: Dictionary[String, Node3D]) -> void:
	_bodies = bodies
	var cars := bodies.size()
	clods = _pool(kit, parent, Meshes.kept_clod(), _clod_kind())
	dust = _pool(kit, parent, Meshes.kept_dust(), _dust_kind())
	marks = _pool(kit, parent, Meshes.kept_mark(), _mark_kind())
	_clod_due.resize(cars)
	_dust_due.resize(cars)
	_ends.resize(cars * BACK_WHEELS)
	_marking.resize(_ends.size())
	leaves = Leaves.new(kit, parent, bodies)
	clear()


## Its draws, for the first draw in the count.
func pools() -> Array[MultiMeshInstance3D]:
	return [clods, dust, marks, leaves.many]


## A new race: nothing is out.
func clear() -> void:
	for pool in _pools:
		pool.clear()
	leaves.clear()
	_clod_due.fill(-1.0)
	_dust_due.fill(-1.0)
	_marking.fill(0)
	_last_s = -INF
	_over_s = 0.0


## One picture, after the cars are placed; `step_s` counts only once the race is over.
func update(session: RaceSession, step_s: float) -> void:
	var now := session.blend.time_s(session.sim, session.draw_share())
	var over := session.sim.race_over()
	if over:
		_over_s += step_s
		now += _over_s
	# At the same time as the picture before, nothing new is thrown.
	elif now > _last_s:
		_throw(session, now)
	leaves.update(session, now)
	_last_s = now
	for pool in _pools:
		pool.draw(now)


func _throw(session: RaceSession, now: float) -> void:
	var at := -1
	for id: String in _bodies:
		at += 1
		if not session.sim.cars.has(id):
			continue
		var car: RallyCar = session.sim.cars[id]
		var slow := car.edges.slowed_by_grass() and not car.airborne()
		var body := _bodies[id]
		_clod_due[at] = _throw_clods(body, _clod_due[at], now) if slow else -1.0
		_dust_due[at] = _throw_dust(body, _dust_due[at], now) if slow else -1.0
		_mark(body, at, slow and car.edges.on_grass(), now)


# Throws what is due by `now` and returns when the next one is.
func _throw_clods(body: Node3D, due: float, now: float) -> float:
	var next := now if due < 0.0 else maxf(due, now - CATCH_UP_S)
	while next <= now:
		_thrown += 1
		var basis := body.transform.basis
		var from := _thrown_from(body)
		# Back, up and to the side, in the car's units a second.
		var way := basis * Vector3(lerpf(-1.4, 1.4, _chance(0.618)), lerpf(3.0, 4.8, _chance(0.755)),
			lerpf(1.0, 2.5, _chance(0.57)))
		var size := lerpf(CLOD_SIZE_UNITS.x, CLOD_SIZE_UNITS.y, _chance(0.414)) * basis.get_scale().x
		var turned := Basis(Vector3.UP, TAU * _chance(0.303)).scaled(Vector3.ONE * size)
		_pools[0].add(from, way, turned, next)
		next += CLOD_EVERY_S
	return next


func _throw_dust(body: Node3D, due: float, now: float) -> float:
	var next := now if due < 0.0 else maxf(due, now - CATCH_UP_S)
	while next <= now:
		_thrown += 1
		var basis := body.transform.basis
		var from := _thrown_from(body)
		var way := basis * Vector3(lerpf(-0.6, 0.6, _chance(0.618)), lerpf(0.3, 0.9, _chance(0.755)),
			lerpf(0.6, 1.4, _chance(0.57)))
		var size := DUST_SIZE_UNITS * basis.get_scale().x
		_pools[1].add(from, way, Basis.IDENTITY.scaled(Vector3.ONE * size), next)
		next += DUST_EVERY_S
	return next


# A piece of mark behind each back wheel, each time it has gone far enough.
func _mark(body: Node3D, car: int, on: bool, now: float) -> void:
	var vehicle: Vehicle = body.get_meta(Vehicle.META)
	for wheel in BACK_WHEELS:
		var at := car * BACK_WHEELS + wheel
		if not on:
			_marking[at] = 0
			continue
		var point := body.transform * vehicle.rear_hubs[wheel]
		point.y = MARK_UP
		var way := point - _ends[at]
		var length := way.length()
		if _marking[at] == 1 and length < MARK_EVERY_UNITS:
			continue
		if _marking[at] == 1 and length < LEAP_UNITS:
			var ahead := way / length
			var side := Vector3.UP.cross(ahead) * MARK_WIDE_UNITS * body.transform.basis.get_scale().x
			var shape := Basis(side, Vector3.UP, ahead * length * MARK_LAP)
			_pools[2].add(_ends[at] + way / 2.0, Vector3.ZERO, shape, now)
		_ends[at] = point
		_marking[at] = 1


# Behind one rear wheel and then the other, in the world.
func _thrown_from(body: Node3D) -> Vector3:
	var vehicle: Vehicle = body.get_meta(Vehicle.META)
	return body.transform * vehicle.behind(_thrown % 2, THROWN_SHORT)


# A spread of values 0..1 that is the same in every run.
func _chance(step: float) -> float:
	return fposmod(_thrown * step, 1.0)


func _pool(kit: Kit, parent: Node, mesh: Mesh, kind: Pool.Kind) -> MultiMeshInstance3D:
	var none: Array[Transform3D] = []
	var many := kit.multi(mesh, kind.node_name, none, false, parent)
	var pool := Pool.new(many, kind, kind.places_a_car * _bodies.size())
	_pools.append(pool)
	return pool.many


static func _clod_kind() -> Pool.Kind:
	var out := Pool.Kind.new()
	out.node_name = "Clods"
	out.places_a_car = CLODS_A_CAR
	out.life_s = CLOD_LIFE_S
	out.gravity = 12.0
	out.goes_from = 0.7
	out.shrinks = true
	out.floor_up = 0.1
	return out


static func _dust_kind() -> Pool.Kind:
	var out := Pool.Kind.new()
	out.node_name = "Dust"
	out.places_a_car = DUST_A_CAR
	out.life_s = DUST_LIFE_S
	out.grow = Vector2(0.45, 1.0)
	out.alpha = DUST_ALPHA
	out.goes_from = 0.3
	out.floor_up = 0.1
	return out


static func _mark_kind() -> Pool.Kind:
	var out := Pool.Kind.new()
	out.node_name = "WheelMarks"
	out.places_a_car = MARKS_A_CAR
	out.life_s = MARK_LIFE_S
	out.alpha = MARK_ALPHA
	out.goes_from = 0.5
	out.floor_up = MARK_UP
	out.stays = true
	return out
