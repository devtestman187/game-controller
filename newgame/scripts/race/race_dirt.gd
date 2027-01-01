## The dirt of the cars that are slow from grass: clods and dust from the back wheels, and wheel marks on the grass that
## fade. Three fixed pools, made before the race, serve all cars (race_thrown.gd).
extends "res://scripts/race/race_thrown.gd"

const Meshes := preload("res://scripts/race/race_dirt_meshes.gd")
const Leaves := preload("res://scripts/race/race_leaves.gd")
const Trail := preload("res://scripts/race/race_wheel_trail.gd")

## Places in each pool for one car: what its rate keeps out, and some to spare.
const CLODS_A_CAR := 16
const DUST_A_CAR := 12
## A mark's life at the grass's speed takes about 35 places; a fast car's setting about twice that.
const MARKS_A_CAR := 80
const CLOD_EVERY_S := 1.0 / 24.0
const DUST_EVERY_S := 1.0 / 12.0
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
## Clods and dust come off this far short of a rear wheel's hind edge, in the car's units (vehicle.gd behind()).
const THROWN_SHORT := 0.25

var clods: MultiMeshInstance3D
var dust: MultiMeshInstance3D
var marks: MultiMeshInstance3D
## The hedge's leaves go by the same clock as the dirt.
var leaves: Leaves

var _clod: Throw
var _puff: Throw
var _trail: Trail
## By car, in the bodies' order: when the next clod and dust are due, -1 while the car throws none.
var _clod_due := PackedFloat64Array()
var _dust_due := PackedFloat64Array()


func _init(kit: Kit, parent: Node, bodies: Dictionary[String, Node3D]) -> void:
	super(bodies)
	var cars := bodies.size()
	_clod = _clod_throw(_pool(kit, parent, Meshes.kept_clod(), _clod_kind(), CLODS_A_CAR * cars))
	_puff = _dust_throw(_pool(kit, parent, Meshes.kept_dust(), _dust_kind(), DUST_A_CAR * cars))
	var mark_pool := _pool(kit, parent, Meshes.kept_mark(), _mark_kind(), MARKS_A_CAR * cars)
	_trail = Trail.new(mark_pool, cars, MARK_WIDE_UNITS, MARK_EVERY_UNITS, MARK_UP)
	clods = _clod.pool.many
	dust = _puff.pool.many
	marks = mark_pool.many
	leaves = Leaves.new(kit, parent, bodies)
	clear()


## Its draws, for the first draw in the count.
func pools() -> Array[MultiMeshInstance3D]:
	return [clods, dust, marks, leaves.many]


func clear() -> void:
	super()
	leaves.clear()
	_trail.clear()
	_clod_due = _none_due()
	_dust_due = _none_due()


func _throws(car: RallyCar) -> bool:
	return car.edges.slowed_by_grass() and not car.airborne()


func _throw_car(at: int, car: RallyCar, body: Node3D, now: float) -> void:
	_clod_due[at] = _throw(_clod, body, _clod_due[at], now)
	_dust_due[at] = _throw(_puff, body, _dust_due[at], now)
	_trail.lay(at, body, car.edges.on_grass(), now)


func _stop_car(at: int, body: Node3D, now: float) -> void:
	_clod_due[at] = -1.0
	_dust_due[at] = -1.0
	_trail.lay(at, body, false, now)


func _beside(session: RaceSession, now: float) -> void:
	leaves.update(session.sim.track, _cars, now)


static func _clod_throw(into: Pool) -> Throw:
	var out := Throw.new()
	out.pool = into
	out.every_s = CLOD_EVERY_S
	out.short_units = THROWN_SHORT
	out.side = [-1.4, 1.4]
	out.up = [3.0, 4.8]
	out.back = [1.0, 2.5]
	out.size = [CLOD_SIZE_UNITS.x, CLOD_SIZE_UNITS.y]
	out.turned = true
	return out


static func _dust_throw(into: Pool) -> Throw:
	var out := Throw.new()
	out.pool = into
	out.every_s = DUST_EVERY_S
	out.short_units = THROWN_SHORT
	out.side = [-0.6, 0.6]
	out.up = [0.3, 0.9]
	out.back = [0.6, 1.4]
	out.size = [DUST_SIZE_UNITS, DUST_SIZE_UNITS]
	return out


static func _clod_kind() -> Pool.Kind:
	var out := Pool.Kind.new()
	out.node_name = "Clods"
	out.life_s = CLOD_LIFE_S
	out.gravity = 12.0
	out.goes_from = 0.7
	out.shrinks = true
	out.floor_up = 0.1
	return out


static func _dust_kind() -> Pool.Kind:
	var out := Pool.Kind.new()
	out.node_name = "Dust"
	out.life_s = DUST_LIFE_S
	out.grow = Vector2(0.45, 1.0)
	out.alpha = DUST_ALPHA
	out.goes_from = 0.3
	out.floor_up = 0.1
	return out


static func _mark_kind() -> Pool.Kind:
	var out := Pool.Kind.new()
	out.node_name = "WheelMarks"
	out.life_s = MARK_LIFE_S
	out.alpha = MARK_ALPHA
	out.goes_from = 0.5
	out.floor_up = MARK_UP
	out.stays = true
	return out
