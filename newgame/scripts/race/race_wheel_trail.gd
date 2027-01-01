## The marks the back wheels leave: a piece behind each wheel each time it has gone far enough, laid in a pool whose
## bits stay and fade.
extends RefCounted

const Vehicle := preload("res://scripts/vehicles/vehicle.gd")
const Pool := preload("res://scripts/race/race_dirt_pool.gd")

## A little longer than the way, so that the pieces join.
const LAP := 1.15
## A wheel that moved farther than this in one picture was put there, and leaves no mark on the way.
const LEAP_UNITS := 2.0
## A car has two rear wheels, whatever it is (vehicle.gd).
const BACK_WHEELS := 2

var _pool: Pool
var _wide_units: float
var _every_units: float
var _up_units: float
## By car and back wheel: where the mark so far ends, and whether there is one.
var _ends := PackedVector3Array()
var _marking := PackedByteArray()


## Marks for this many cars, a piece every `every_units`, `wide_units` wide for a car of size 1, at the height `up_units`.
func _init(pool: Pool, cars: int, wide_units: float, every_units: float, up_units: float) -> void:
	_pool = pool
	_wide_units = wide_units
	_every_units = every_units
	_up_units = up_units
	_ends.resize(cars * BACK_WHEELS)
	_marking.resize(_ends.size())


## A new race: the next piece begins a mark.
func clear() -> void:
	_marking.fill(0)


## The car at this place among the bodies, in this picture. Where a wheel's middle is, or with `flat_up` its foot, is
## where the mark goes; a foot higher than that leaves none.
func lay(car: int, body: Node3D, on: bool, now: float, flat_up := INF) -> void:
	if not on:
		for wheel in BACK_WHEELS:
			_marking[car * BACK_WHEELS + wheel] = 0
		return
	var vehicle: Vehicle = body.get_meta(Vehicle.META)
	for wheel in BACK_WHEELS:
		var at := car * BACK_WHEELS + wheel
		var from := vehicle.rear_hubs[wheel]
		if flat_up != INF:
			from.y = 0.0
		var point := body.transform * from
		if point.y > flat_up:
			_marking[at] = 0
			continue
		point.y = _up_units
		var way := point - _ends[at]
		var length := way.length()
		if _marking[at] == 1 and length < _every_units:
			continue
		if _marking[at] == 1 and length < LEAP_UNITS:
			var ahead := way / length
			var side := Vector3.UP.cross(ahead) * _wide_units * body.transform.basis.get_scale().x
			_pool.add(_ends[at] + way / 2.0, Vector3.ZERO, Basis(side, Vector3.UP, ahead * length * LAP), now)
		_ends[at] = point
		_marking[at] = 1
