## One kind of dirt: a fixed number of places in one MultiMesh, the oldest taken over when all are used. A bit of dirt is
## worked out from its start and the race's time alone, so a picture at the same time is the same picture.
extends RefCounted

## A transform's twelve numbers and a color's four.
const NUMBERS := 16


## How one kind of dirt lives.
class Kind extends RefCounted:
	var node_name: String
	var places_a_car: int
	var life_s: float
	## Down, in units a second squared.
	var gravity: float
	## The size at birth and at the end, as shares of the size given.
	var grow := Vector2.ONE
	var alpha := 1.0
	## The share of the life after which it goes: by getting smaller if it shrinks, else by fading.
	var goes_from: float
	var shrinks := false
	## The height nothing falls under.
	var floor_up: float
	## How fast a bit rolls about its own length, 0 for one that keeps its turn.
	var flutter_rad_per_s := 0.0


var many: MultiMeshInstance3D

var _kind: Kind
var _born := PackedFloat64Array()
var _from := PackedVector3Array()
var _way := PackedVector3Array()
var _shape: Array[Basis] = []
var _buffer := PackedFloat32Array()
var _next := 0
## The time the last bit out is gone: from then on a picture has nothing to do here.
var _done_s := -INF


func _init(drawn: MultiMeshInstance3D, kind: Kind, room: int) -> void:
	many = drawn
	_kind = kind
	many.multimesh.instance_count = 0
	many.multimesh.use_colors = true
	many.multimesh.instance_count = room
	_born.resize(room)
	_from.resize(room)
	_way.resize(room)
	_shape.resize(room)
	_buffer.resize(room * NUMBERS)
	clear()


func clear() -> void:
	_born.fill(-INF)
	_done_s = -INF
	_next = 0
	_show(0)


func add(at: Vector3, way: Vector3, shape: Basis, born_s: float) -> void:
	_born[_next] = born_s
	_from[_next] = at
	_way[_next] = way
	_shape[_next] = shape
	_next = (_next + 1) % _born.size()
	_done_s = maxf(_done_s, born_s + _kind.life_s)


func draw(now_s: float) -> void:
	if now_s >= _done_s:
		_show(0)
		return
	var count := 0
	for i in _born.size():
		var age := now_s - _born[i]
		if age >= 0.0 and age < _kind.life_s:
			_put(count, i, age)
			count += 1
	_show(count)
	if count > 0:
		many.multimesh.buffer = _buffer


func _show(count: int) -> void:
	many.multimesh.visible_instance_count = count
	many.visible = count > 0


# A buffer holds, for each place, three rows of four numbers and the color.
func _put(place: int, i: int, age: float) -> void:
	var share := age / _kind.life_s
	var left := 1.0 if share <= _kind.goes_from else (1.0 - share) / (1.0 - _kind.goes_from)
	var size := lerpf(_kind.grow.x, _kind.grow.y, share) * (left if _kind.shrinks else 1.0)
	var at := _from[i] + _way[i] * age + Vector3.DOWN * (_kind.gravity * age * age / 2.0)
	at.y = maxf(at.y, _kind.floor_up)
	var shape := _shape[i]
	if _kind.flutter_rad_per_s != 0.0:
		shape = Basis(shape.x.normalized(), _kind.flutter_rad_per_s * age) * shape
	var from := place * NUMBERS
	for row in 3:
		_buffer[from + row * 4] = shape.x[row] * size
		_buffer[from + row * 4 + 1] = shape.y[row] * size
		_buffer[from + row * 4 + 2] = shape.z[row] * size
		_buffer[from + row * 4 + 3] = at[row]
	_buffer[from + 12] = 1.0
	_buffer[from + 13] = 1.0
	_buffer[from + 14] = 1.0
	_buffer[from + 15] = _kind.alpha * (1.0 if _kind.shrinks else left)
