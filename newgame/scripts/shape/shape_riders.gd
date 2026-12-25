## Which pieces of a finished picture lie on which, so that what lies on a piece rides along when it hops. Pieces are
## numbered as the ending holds them; worked out once, from their outlines where they lie.
extends RefCounted

const Models := preload("res://scripts/shape/shape_models.gd")
const Placed := preload("res://scripts/shape/shape_placed.gd")

## Outlines that share less than this, in square board units, only touch: neighbors share an edge, not a patch. Any
## real patch counts, as it shows: the library's smallest are 0.03 (dragon) and 0.16 (butterfly).
const SHARED_LEAST_UNITS2 := 0.01

## For each piece: the pieces of a lower layer that it covers.
var _under: Array[PackedInt32Array] = []
## The pieces from the lowest layer up, so that a lift is carried through a chain in one pass.
var _upward: Array[int] = []


## layers: each piece's height on the board.
func _init(lies: Array[Placed], layers: PackedFloat32Array) -> void:
	var outlines: Array[PackedVector2Array] = []
	for placed in lies:
		var rim := Models.rim_of(placed.piece.outline)
		outlines.append(Transform2D(deg_to_rad(placed.angle_deg), placed.pos) * rim)
	for i in lies.size():
		var under := PackedInt32Array()
		for j in outlines.size():
			if layers[j] < layers[i] and _shared_units2(outlines[i], outlines[j]) >= SHARED_LEAST_UNITS2:
				under.append(j)
		_under.append(under)
		_upward.append(i)
	_upward.sort_custom(func(a: int, b: int) -> bool: return layers[a] < layers[b])


## Each piece's lift: the highest among its own and those of all it lies on, directly or through others.
func carried(own: PackedFloat32Array) -> PackedFloat32Array:
	var out := own.duplicate()
	for i in _upward:
		for j in _under[i]:
			out[i] = maxf(out[i], out[j])
	return out


static func _shared_units2(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var sum := 0.0
	for patch in Geometry2D.intersect_polygons(a, b):
		var twice := 0.0
		for k in patch.size():
			twice += patch[k].cross(patch[(k + 1) % patch.size()])
		sum += absf(twice) / 2.0
	return sum
