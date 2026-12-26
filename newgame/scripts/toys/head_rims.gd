## The outlines of the heads' flat parts, as seen from the front. They are given in the points of the approved drawing,
## whose head has a radius of 46 round (64, 76), and come back in the units of a head of radius 1.
extends RefCounted

const POINT := 1.0 / 46.0
const MIDDLE := Vector2(64, 76)
## How far along each edge a corner is rounded off, and the pieces each round corner has.
const CUT := 0.22
const PIECES := 3


static func at(x: float, y: float) -> Vector2:
	return Vector2(x - MIDDLE.x, MIDDLE.y - y) * POINT


## The drawing's points for one side; `side` -1 keeps them, 1 mirrors them to the other.
static func side_of(points: PackedVector2Array, side: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(at(MIDDLE.x - side * (p.x - MIDDLE.x), p.y))
	return out


## The same shape with soft corners.
static func soft(corners: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in corners.size():
		var here := corners[i]
		var from := here.lerp(corners[(i + corners.size() - 1) % corners.size()], CUT)
		var to := here.lerp(corners[(i + 1) % corners.size()], CUT)
		for piece in PIECES:
			var t := float(piece) / (PIECES - 1)
			out.append(from.lerp(here, t).lerp(here.lerp(to, t), t))
	return out


## `count` round tufts of radius `tuft` with their middles `ring` from the head's: the edge round all of them.
static func scallops(count: int, ring: float, tuft: float, pieces: int) -> PackedVector2Array:
	var half := PI / count
	# Where two neighbors cross, outside the ring.
	var notch := ring * cos(half) + sqrt(tuft * tuft - pow(ring * sin(half), 2.0))
	var out := PackedVector2Array()
	for i in count:
		var middle := Vector2.from_angle(TAU * i / count) * ring
		var from := (Vector2.from_angle(TAU * i / count - half) * notch - middle).angle()
		var to := (Vector2.from_angle(TAU * i / count + half) * notch - middle).angle()
		var reach := fposmod(to - from, TAU)
		for piece in pieces:
			out.append(middle + Vector2.from_angle(from + reach * piece / pieces) * tuft)
	return out


## A line `wide` across from `from` to `to`, in the units of the head, with corners along it so that it can bend.
static func line(from: Vector2, to: Vector2, wide: float) -> PackedVector2Array:
	var side := (to - from).orthogonal().normalized() * wide * 0.5
	var out := PackedVector2Array()
	for piece in PIECES:
		out.append(from.lerp(to, float(piece) / (PIECES - 1)) + side)
	for piece in PIECES:
		out.append(to.lerp(from, float(piece) / (PIECES - 1)) - side)
	return out
