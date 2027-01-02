## The look of a drift and of a boost, read from each car's state alone, so that a late picture is still right: skid marks
## and smoke from a drift's first moment, blue sparks at level 1, orange stars and twice as many at level 2, a toy flame
## while a boost lasts. It all stays low behind the car, and a car in the air shows nothing. Five draws made before the
## race serve all cars (race_thrown.gd).
extends "res://scripts/race/race_thrown.gd"

const Meshes := preload("res://scripts/race/race_drift_meshes.gd")
const Trail := preload("res://scripts/race/race_wheel_trail.gd")

## Places in each pool, shared by all cars, so that each place counts little in the world's triangle limit: enough for
## two or three cars drifting at once; with more, the oldest bit goes a little early.
const MARK_PLACES := 144
const SMOKE_PLACES := 24
const BLUE_PLACES := 20
const ORANGE_PLACES := 30
const SMOKE_EVERY_S := 1.0 / 14.0
const BLUE_EVERY_S := 1.0 / 20.0
const ORANGE_EVERY_S := 1.0 / 40.0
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
## Smoke and sparks come off this far short of a rear wheel's hind edge, in the car's units (vehicle.gd behind()).
const THROWN_SHORT := 0.1
## The back of the car, under its wind-up key.
const FLAME_AT := Vector3(0.0, 0.55, 2.05)
## The flame shrinks away over the boost's last moment.
const FLAME_OUT_S := 0.15
const FLICKER := 0.15
const FLICKER_RAD_PER_S := 45.0
## A place in a MultiMesh's buffer with no color, as rows of four numbers.
const PLACE_ROWS := 3

var flames: MultiMeshInstance3D

var _puff: Throw
## Level 1's blue diamonds, and level 2's orange stars at twice the rate.
var _blue: Throw
var _orange: Throw
var _trail: Trail
## By car, in the bodies' order: when the next puff and spark are due, -1 while there are none.
var _smoke_due := PackedFloat64Array()
var _spark_due := PackedFloat64Array()
var _flame_rows := PackedVector4Array()
## The count the flames were last given, so that they are not told the same again.
var _flames_shown := -1


func _init(kit: Kit, parent: Node, bodies: Dictionary[String, Node3D]) -> void:
	super(bodies)
	var cars := bodies.size()
	_trail = Trail.new(_pool(kit, parent, Meshes.kept_mark(), _mark_kind(), MARK_PLACES), cars, MARK_WIDE_UNITS,
		MARK_EVERY_UNITS, MARK_UP)
	_puff = _smoke_throw(_pool(kit, parent, Meshes.kept_smoke(), _smoke_kind(), SMOKE_PLACES))
	_blue = _spark_throw(_pool(kit, parent, Meshes.kept_blue(), _spark_kind("BlueSparks"), BLUE_PLACES),
		BLUE_EVERY_S, BLUE_SIZE_UNITS)
	_orange = _spark_throw(_pool(kit, parent, Meshes.kept_orange(), _spark_kind("OrangeSparks"), ORANGE_PLACES),
		ORANGE_EVERY_S, ORANGE_SIZE_UNITS)
	var none: Array[Transform3D] = []
	none.resize(cars)
	none.fill(Transform3D.IDENTITY)
	flames = kit.multi(Meshes.kept_flame(), "Flames", none, false, parent)
	_flame_rows.resize(cars * PLACE_ROWS)
	clear()


## Its draws, in this order: marks, smoke, blue sparks, orange stars, flames.
func pools() -> Array[MultiMeshInstance3D]:
	return [_pools[0].many, _pools[1].many, _pools[2].many, _pools[3].many, flames]


func clear() -> void:
	super()
	_trail.clear()
	_show_flames(0)
	_smoke_due = _none_due()
	_spark_due = _none_due()


## Whether the car leaves skid marks; the tires are heard while it does.
static func skids(car: RallyCar) -> bool:
	return car.drifting() and not car.airborne() and not car.edges.on_grass()


func _throws(car: RallyCar) -> bool:
	return car.drifting() and not car.airborne()


func _throw_car(at: int, car: RallyCar, body: Node3D, now: float) -> void:
	var tier := car.drift_tier()
	_smoke_due[at] = _throw(_puff, body, _smoke_due[at], now)
	_spark_due[at] = _throw(_orange if tier > 1 else _blue, body, _spark_due[at], now) if tier > 0 else -1.0
	_trail.lay(at, body, skids(car), now, FLAT_UP)


func _stop_car(at: int, body: Node3D, now: float) -> void:
	_smoke_due[at] = -1.0
	_spark_due[at] = -1.0
	_trail.lay(at, body, false, now)


# A flame behind each car on the ground whose boost lasts, packed to the front; none once the race is over.
func _beside(session: RaceSession, now: float) -> void:
	if session.sim.race_over():
		_show_flames(0)
		return
	var count := 0
	for at in _cars.size():
		var car := _cars[at]
		var boost_s := 0.0 if car == null else _boost_left_s(car)
		if boost_s <= 0.0 or car.airborne():
			continue
		var beat := 1.0 + FLICKER * sin(now * FLICKER_RAD_PER_S + at * 2.0)
		var left := minf(1.0, boost_s / FLAME_OUT_S)
		var size := Vector3(left, left, left * beat)
		var placed := _bodies[at].transform * Transform3D(Basis.from_scale(size), FLAME_AT)
		var turned := placed.basis.transposed()
		var from := count * PLACE_ROWS
		_flame_rows[from] = Vector4(turned.x.x, turned.x.y, turned.x.z, placed.origin.x)
		_flame_rows[from + 1] = Vector4(turned.y.x, turned.y.y, turned.y.z, placed.origin.y)
		_flame_rows[from + 2] = Vector4(turned.z.x, turned.z.y, turned.z.z, placed.origin.z)
		count += 1
	_show_flames(count)
	if count > 0:
		flames.multimesh.buffer = _flame_rows.to_byte_array().to_float32_array()


# Seconds left of the extra speed a flame shows: a pad's or bolt's boost, or the new drift's pay.
static func _boost_left_s(car: RallyCar) -> float:
	var drift_s := 0.0 if car.new_drift == null else car.new_drift.pay_left_s()
	return maxf(car.boost_remaining, drift_s)


func _show_flames(count: int) -> void:
	if count == _flames_shown:
		return
	_flames_shown = count
	flames.multimesh.visible_instance_count = count
	flames.visible = count > 0


static func _smoke_throw(into: Pool) -> Throw:
	var out := Throw.new()
	out.pool = into
	out.every_s = SMOKE_EVERY_S
	out.short_units = THROWN_SHORT
	out.side = [-0.5, 0.5]
	out.up = [0.2, 0.6]
	out.back = [0.5, 1.3]
	out.size = [SMOKE_SIZE_UNITS, SMOKE_SIZE_UNITS]
	return out


static func _spark_throw(into: Pool, every_s: float, size_units: float) -> Throw:
	var out := Throw.new()
	out.pool = into
	out.every_s = every_s
	out.short_units = THROWN_SHORT
	out.side = [0.6, 1.8]
	out.up = [0.8, 1.7]
	out.back = [1.0, 2.6]
	out.size = [size_units, size_units]
	out.turned = true
	out.outward = true
	return out


static func _mark_kind() -> Pool.Kind:
	var out := Pool.Kind.new()
	out.node_name = "SkidMarks"
	out.life_s = MARK_LIFE_S
	out.alpha = MARK_ALPHA
	out.goes_from = 0.6
	out.floor_up = MARK_UP
	out.stays = true
	return out


static func _smoke_kind() -> Pool.Kind:
	var out := Pool.Kind.new()
	out.node_name = "DriftSmoke"
	out.life_s = SMOKE_LIFE_S
	out.grow = Vector2(0.45, 1.0)
	out.alpha = SMOKE_ALPHA
	out.goes_from = 0.3
	out.floor_up = 0.1
	return out


static func _spark_kind(node_name: String) -> Pool.Kind:
	var out := Pool.Kind.new()
	out.node_name = node_name
	out.life_s = SPARK_LIFE_S
	out.gravity = 8.0
	out.goes_from = 0.6
	out.shrinks = true
	out.floor_up = 0.1
	return out
