## One kind of dirt: a fixed number of places in one MultiMesh, the oldest taken over when all are used. A bit of dirt is
## worked out from its start and the race's time alone, so a picture at the same time is the same picture. A picture
## looks only at the run of places from the oldest bit still out to the newest.
## A kind that moves is worked out again in every picture and packed to the front of the MultiMesh. A kind that stays
## keeps its own place there, is written when it is made and after that only fades; a gone one is left without a size.
## Its bits must be added in the order they are born.
extends RefCounted

## A transform's twelve numbers and a color's four.
const NUMBERS := 16


## How one kind of dirt lives.
class Kind extends RefCounted:
	var node_name: String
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
	## Never moves, turns or changes size.
	var stays := false


var many: MultiMeshInstance3D

var _kind: Kind
var _born := PackedFloat64Array()
var _from := PackedVector3Array()
var _way := PackedVector3Array()
var _shape: Array[Basis] = []
var _buffer := PackedFloat32Array()
var _next := 0
## The run: its first place and how many places it has.
var _oldest := 0
var _run := 0
## Whether something was added or written since the MultiMesh was last brought up to date.
var _changed := false
var _drawn_s := -INF
## The count the MultiMesh was last given, so that it is not told the same again.
var _shown := -1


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


## A value 0..1 for the bit thrown as the `count`th, spread over the bits and the same in every run; each thing chosen
## has a step of its own.
static func spread(count: int, step: float) -> float:
	return fposmod(count * step, 1.0)


func clear() -> void:
	_born.fill(-INF)
	_next = 0
	_oldest = 0
	_run = 0
	_changed = false
	_drawn_s = -INF
	_shown = -1
	_show(0)


func add(at: Vector3, way: Vector3, shape: Basis, born_s: float) -> void:
	_born[_next] = born_s
	_from[_next] = at
	_way[_next] = way
	_shape[_next] = shape
	if _kind.stays:
		_write(_next * NUMBERS, shape, at, 1.0, _kind.alpha)
	var room := _born.size()
	_next = (_next + 1) % room
	# In a full ring the new bit has taken the oldest one's place.
	_run = mini(_run + 1, room)
	_oldest = posmod(_next - _run, room)
	_changed = true


func draw(now_s: float) -> void:
	# The same time with nothing new is the same picture.
	if now_s == _drawn_s and not _changed:
		return
	_drawn_s = now_s
	while _run > 0 and now_s - _born[_oldest] >= _kind.life_s:
		_drop_oldest()
	if _run == 0:
		_show(0)
	elif _kind.stays:
		_fade(now_s)
	else:
		_move(now_s)
	_changed = false


func _drop_oldest() -> void:
	if _kind.stays:
		for n in NUMBERS:
			_buffer[_oldest * NUMBERS + n] = 0.0
		_changed = true
	_oldest = (_oldest + 1) % _born.size()
	_run -= 1


# The places are packed in the ring's order, the part that has wrapped round first: the order of drawing.
func _move(now_s: float) -> void:
	var room := _born.size()
	var end := _oldest + _run
	var count := 0
	if end > room:
		count = _pack(0, end - room, now_s, count)
	count = _pack(_oldest, mini(end, room), now_s, count)
	_show(count)
	if count > 0:
		many.multimesh.buffer = _buffer


# Works out the places from `first` up to `end` into the buffer behind the `count` there, and returns the new count.
func _pack(first: int, end: int, now_s: float, count: int) -> int:
	for i in range(first, end):
		var age := now_s - _born[i]
		if age >= 0.0 and age < _kind.life_s:
			_put(count, i, age)
			count += 1
	return count


# Bits that stay are born in order, so from the oldest on the first one not yet fading ends the work.
func _fade(now_s: float) -> void:
	var room := _born.size()
	for k in _run:
		var i := (_oldest + k) % room
		var share := (now_s - _born[i]) / _kind.life_s
		if share <= _kind.goes_from:
			break
		_buffer[i * NUMBERS + 15] = _kind.alpha * _left(share)
		_changed = true
	_show(room if _oldest + _run > room else _oldest + _run)
	if _changed:
		many.multimesh.buffer = _buffer


func _show(count: int) -> void:
	if count == _shown:
		return
	_shown = count
	many.multimesh.visible_instance_count = count
	many.visible = count > 0


# What is left of a bit: all of it up to `goes_from`, then less and less down to nothing at the end of its life.
func _left(share: float) -> float:
	return 1.0 if share <= _kind.goes_from else (1.0 - share) / (1.0 - _kind.goes_from)


func _put(place: int, i: int, age: float) -> void:
	var share := age / _kind.life_s
	var left := _left(share)
	var size := lerpf(_kind.grow.x, _kind.grow.y, share) * (left if _kind.shrinks else 1.0)
	var at := _from[i] + _way[i] * age + Vector3.DOWN * (_kind.gravity * age * age / 2.0)
	at.y = maxf(at.y, _kind.floor_up)
	var shape := _shape[i]
	if _kind.flutter_rad_per_s != 0.0:
		shape = Basis(shape.x.normalized(), _kind.flutter_rad_per_s * age) * shape
	_write(place * NUMBERS, shape, at, size, _kind.alpha * (1.0 if _kind.shrinks else left))


# A buffer holds, for each place, three rows of four numbers and the color.
func _write(from: int, shape: Basis, at: Vector3, size: float, alpha: float) -> void:
	for row in 3:
		_buffer[from + row * 4] = shape.x[row] * size
		_buffer[from + row * 4 + 1] = shape.y[row] * size
		_buffer[from + row * 4 + 2] = shape.z[row] * size
		_buffer[from + row * 4 + 3] = at[row]
	_buffer[from + 12] = 1.0
	_buffer[from + 13] = 1.0
	_buffer[from + 14] = 1.0
	_buffer[from + 15] = alpha
