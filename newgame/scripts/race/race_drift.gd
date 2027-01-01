## The look of a drift and of a boost, read from each car's state alone, so that a late picture is still right: skid marks
## and smoke from a drift's first moment, blue sparks at level 1, orange stars and twice as many at level 2, a toy flame
## while a boost lasts. It all stays low behind the car, and a car in the air shows nothing. It goes by the race's time,
## so a pause freezes it. Five draws made before the race serve all cars.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Vehicle := preload("res://scripts/vehicles/vehicle.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Pool := preload("res://scripts/race/race_dirt_pool.gd")
const Meshes := preload("res://scripts/race/race_drift_meshes.gd")

## Places in each pool, shared by all cars, so that each place counts little in the world's triangle limit: enough for
## two or three cars drifting at once; with more, the oldest bit goes a little early.
const MARK_PLACES := 144
const SMOKE_PLACES := 24
const BLUE_PLACES := 20
const ORANGE_PLACES := 30
const SMOKE_EVERY_S := 1.0 / 14.0
const BLUE_EVERY_S := 1.0 / 20.0
const ORANGE_EVERY_S := 1.0 / 40.0
## A late picture makes up no more than this much.
const CATCH_UP_S := 0.1
const MARK_LIFE_S := 2.5
const SMOKE_LIFE_S := 0.5
const SPARK_LIFE_S := 0.3
const MARK_ALPHA := 0.65
const SMOKE_ALPHA := 0.8
## Large enough to read on the big screen seen from a sofa.
const SMOKE_SIZE_UNITS := 0.65
const BLUE_SIZE_UNITS := 0.38
const ORANGE_SIZE_UNITS := 0.36
const MARK_WIDE_UNITS := 0.32
const MARK_EVERY_UNITS := 0.6
## Over the road and its dashes, under the start line and the pads.
const MARK_UP := 0.065
## A wheel higher than this stands on a ramp and leaves no mark.
const FLAT_UP := 0.02
## A little longer than the way, so that the pieces join.
const MARK_LAP := 1.15
## A wheel that moved farther than this in one picture was put there, and leaves no mark on the way.
const LEAP_UNITS := 2.0
## A car has two rear wheels, whatever it is (vehicle.gd).
const BACK_WHEELS := 2
## Smoke and sparks come off this far short of a rear wheel's hind edge, in the car's units (vehicle.gd behind()).
const THROWN_SHORT := 0.1
## The back of the car, under its wind-up key.
const FLAME_AT := Vector3(0.0, 0.55, 2.05)
## The flame shrinks away over the boost's last moment.
const FLAME_OUT_S := 0.15
const FLICKER := 0.15
const FLICKER_RAD_PER_S := 45.0
## A place in a MultiMesh's buffer with no color.
const PLACE_NUMBERS := 12

var flames: MultiMeshInstance3D

var _pools: Array[Pool] = []
var _bodies: Dictionary[String, Node3D]
## By car, in the bodies' order: when the next puff and spark are due, -1 while there are none.
var _smoke_due := PackedFloat64Array()
var _spark_due := PackedFloat64Array()
## By car and back wheel: where the mark so far ends, and whether there is one.
var _ends := PackedVector3Array()
var _marking := PackedByteArray()
var _flame_buffer := PackedFloat32Array()
var _last_s := -INF
## Time since the race ended, when its own clock stands: what is out still goes.
var _over_s := 0.0
var _thrown := 0


func _init(kit: Kit, parent: Node, bodies: Dictionary[String, Node3D]) -> void:
	_bodies = bodies
	var cars := bodies.size()
	_pool(kit, parent, Meshes.kept_mark(), _mark_kind())
	_pool(kit, parent, Meshes.kept_smoke(), _smoke_kind())
	_pool(kit, parent, Meshes.kept_blue(), _spark_kind("BlueSparks", BLUE_PLACES))
	_pool(kit, parent, Meshes.kept_orange(), _spark_kind("OrangeSparks", ORANGE_PLACES))
	var none: Array[Transform3D] = []
	none.resize(cars)
	none.fill(Transform3D.IDENTITY)
	flames = kit.multi(Meshes.kept_flame(), "Flames", none, false, parent)
	_flame_buffer.resize(cars * PLACE_NUMBERS)
	_smoke_due.resize(cars)
	_spark_due.resize(cars)
	_ends.resize(cars * BACK_WHEELS)
	_marking.resize(_ends.size())
	clear()


## Its draws, in this order: marks, smoke, blue sparks, orange stars, flames.
func pools() -> Array[MultiMeshInstance3D]:
	return [_pools[0].many, _pools[1].many, _pools[2].many, _pools[3].many, flames]


## A new race: nothing is out.
func clear() -> void:
	for pool in _pools:
		pool.clear()
	_show_flames(0)
	_smoke_due.fill(-1.0)
	_spark_due.fill(-1.0)
	_marking.fill(0)
	_last_s = -INF
	_over_s = 0.0


## Whether the car leaves skid marks; the tires are heard while it does.
static func skids(car: RallyCar) -> bool:
	return car.drifting() and not car.airborne() and not car.edges.on_grass()


## One picture, after the cars are placed; `step_s` counts only once the race is over.
func update(session: RaceSession, step_s: float) -> void:
	var now := session.blend.time_s(session.sim, session.draw_share())
	if session.sim.race_over():
		_over_s += step_s
		now += _over_s
		_show_flames(0)
	else:
		# At the same time as the picture before, nothing new is thrown.
		if now > _last_s:
			_throw(session, now)
		_place_flames(session, now)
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
		var drifting := car.drifting() and not car.airborne()
		var tier := car.drift_tier() if drifting else 0
		var body := _bodies[id]
		_smoke_due[at] = _throw_smoke(body, _smoke_due[at], now) if drifting else -1.0
		_spark_due[at] = _throw_sparks(body, tier, _spark_due[at], now) if tier > 0 else -1.0
		_mark(body, at, skids(car), now)


# Throws what is due by `now` and returns when the next one is.
func _throw_smoke(body: Node3D, due: float, now: float) -> float:
	var next := now if due < 0.0 else maxf(due, now - CATCH_UP_S)
	while next <= now:
		_thrown += 1
		var basis := body.transform.basis
		var way := basis * Vector3(lerpf(-0.5, 0.5, _chance(0.618)), lerpf(0.2, 0.6, _chance(0.755)),
			lerpf(0.5, 1.3, _chance(0.57)))
		var size := SMOKE_SIZE_UNITS * basis.get_scale().x
		_pools[1].add(_behind_wheel(body), way, Basis.IDENTITY.scaled(Vector3.ONE * size), next)
		next += SMOKE_EVERY_S
	return next


# Level 1 throws blue diamonds, level 2 orange stars at twice the rate.
func _throw_sparks(body: Node3D, tier: int, due: float, now: float) -> float:
	var next := now if due < 0.0 else maxf(due, now - CATCH_UP_S)
	while next <= now:
		_thrown += 1
		var basis := body.transform.basis
		var out_side := -1.0 if _thrown % 2 == 0 else 1.0
		var way := basis * Vector3(out_side * lerpf(0.6, 1.8, _chance(0.618)), lerpf(0.8, 1.7, _chance(0.755)),
			lerpf(1.0, 2.6, _chance(0.57)))
		var size := (ORANGE_SIZE_UNITS if tier > 1 else BLUE_SIZE_UNITS) * basis.get_scale().x
		var turned := Basis(Vector3.UP, TAU * _chance(0.303)).scaled(Vector3.ONE * size)
		_pools[3 if tier > 1 else 2].add(_behind_wheel(body), way, turned, next)
		next += ORANGE_EVERY_S if tier > 1 else BLUE_EVERY_S
	return next


# Behind one back wheel and then the other.
func _behind_wheel(body: Node3D) -> Vector3:
	var vehicle: Vehicle = body.get_meta(Vehicle.META)
	return body.transform * vehicle.behind(_thrown % 2, THROWN_SHORT)


# A piece of mark behind each back wheel, each time it has gone far enough, on flat road only.
func _mark(body: Node3D, car: int, on: bool, now: float) -> void:
	var vehicle: Vehicle = body.get_meta(Vehicle.META)
	for wheel in BACK_WHEELS:
		var at := car * BACK_WHEELS + wheel
		var from := vehicle.rear_hubs[wheel]
		var point := body.transform * Vector3(from.x, 0.0, from.z)
		if not on or point.y > FLAT_UP:
			_marking[at] = 0
			continue
		point.y = MARK_UP
		var way := point - _ends[at]
		var length := way.length()
		if _marking[at] == 1 and length < MARK_EVERY_UNITS:
			continue
		if _marking[at] == 1 and length < LEAP_UNITS:
			var ahead := way / length
			var side := Vector3.UP.cross(ahead) * MARK_WIDE_UNITS * body.transform.basis.get_scale().x
			var shape := Basis(side, Vector3.UP, ahead * length * MARK_LAP)
			_pools[0].add(_ends[at] + way / 2.0, Vector3.ZERO, shape, now)
		_ends[at] = point
		_marking[at] = 1


# A flame behind each car on the ground whose boost lasts, packed to the front.
func _place_flames(session: RaceSession, now: float) -> void:
	var count := 0
	var at := -1
	for id: String in _bodies:
		at += 1
		if not session.sim.cars.has(id):
			continue
		var car: RallyCar = session.sim.cars[id]
		if car.boost_remaining <= 0.0 or car.airborne():
			continue
		var beat := 1.0 + FLICKER * sin(now * FLICKER_RAD_PER_S + at * 2.0)
		var left := minf(1.0, car.boost_remaining / FLAME_OUT_S)
		var size := Vector3(left, left, left * beat)
		var placed := _bodies[id].transform * Transform3D(Basis.from_scale(size), FLAME_AT)
		for row in 3:
			var from := count * PLACE_NUMBERS + row * 4
			_flame_buffer[from] = placed.basis.x[row]
			_flame_buffer[from + 1] = placed.basis.y[row]
			_flame_buffer[from + 2] = placed.basis.z[row]
			_flame_buffer[from + 3] = placed.origin[row]
		count += 1
	_show_flames(count)
	if count > 0:
		flames.multimesh.buffer = _flame_buffer


func _show_flames(count: int) -> void:
	flames.multimesh.visible_instance_count = count
	flames.visible = count > 0


# A spread of values 0..1 that is the same in every run.
func _chance(step: float) -> float:
	return fposmod(_thrown * step, 1.0)


func _pool(kit: Kit, parent: Node, mesh: Mesh, kind: Pool.Kind) -> void:
	var none: Array[Transform3D] = []
	var many := kit.multi(mesh, kind.node_name, none, false, parent)
	_pools.append(Pool.new(many, kind, kind.places_a_car))


static func _mark_kind() -> Pool.Kind:
	var out := Pool.Kind.new()
	out.node_name = "SkidMarks"
	out.places_a_car = MARK_PLACES
	out.life_s = MARK_LIFE_S
	out.alpha = MARK_ALPHA
	out.goes_from = 0.6
	out.floor_up = MARK_UP
	out.stays = true
	return out


static func _smoke_kind() -> Pool.Kind:
	var out := Pool.Kind.new()
	out.node_name = "DriftSmoke"
	out.places_a_car = SMOKE_PLACES
	out.life_s = SMOKE_LIFE_S
	out.grow = Vector2(0.45, 1.0)
	out.alpha = SMOKE_ALPHA
	out.goes_from = 0.3
	out.floor_up = 0.1
	return out


static func _spark_kind(node_name: String, places: int) -> Pool.Kind:
	var out := Pool.Kind.new()
	out.node_name = node_name
	out.places_a_car = places
	out.life_s = SPARK_LIFE_S
	out.gravity = 8.0
	out.goes_from = 0.6
	out.shrinks = true
	out.floor_up = 0.1
	return out
