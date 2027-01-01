## The shapes the vehicles' bodies are made of, beside the Mesher's own. Nose toward -Z, as the race's cars.
extends "res://scripts/models.gd".Mesher

const METAL := Color("#c9ced6")
const CREAM := Color("#fff1d6")
const DARK := Color("#333333")
## The lightning bolt and the flame's middle: light on the dark, in every color set.
const YELLOW := Color("#ffe03a")
const ORANGE := Color("#ff8a1c")


## A round bar from one point to another; radii is (at `from`, at `to`).
func rod(from: Vector3, to: Vector3, radii: Vector2, color: Color, sides := 6) -> void:
	var way := to - from
	cylinder(from + way * 0.5, Vector3(radii.x, radii.y, way.length()), color, sides,
		Basis(Quaternion(Vector3.UP, way.normalized())))


## A slab between two flat outlines with as many corners each, given around in order. With `under` off its lower face
## is left out, as it is never seen.
func slab(low: PackedVector3Array, high: PackedVector3Array, color: Color, under := false) -> void:
	var middle := Vector3.ZERO
	for p in low:
		middle += p
	for p in high:
		middle += p
	middle /= low.size() * 2
	var n := low.size()
	for i in n:
		var j := (i + 1) % n
		var out := (low[i] + low[j] + high[i] + high[j]) / 4.0 - middle
		var side := (low[j] - low[i]).cross(high[i] - low[i]).normalized()
		if side.dot(out) < 0.0:
			side = -side
		quad([low[i], low[j], high[j], high[i]], color, side)
	var up := (high[1] - high[0]).cross(high[2] - high[0]).normalized()
	if up.dot(high[0] - low[0]) < 0.0:
		up = -up
	for i in range(1, n - 1):
		flat(high[0], high[i], high[i + 1], color, up)
		if under:
			flat(low[0], low[i], low[i + 1], color, -up)


## A tapered box along z: each end is (z, half width, low y, high y).
func taper(front: Vector4, back: Vector4, color: Color) -> void:
	slab([Vector3(-front.y, front.z, front.x), Vector3(front.y, front.z, front.x),
		Vector3(back.y, back.z, back.x), Vector3(-back.y, back.z, back.x)],
		[Vector3(-front.y, front.w, front.x), Vector3(front.y, front.w, front.x),
		Vector3(back.y, back.w, back.x), Vector3(-back.y, back.w, back.x)], color, true)


## A mudguard: an arc of flat pieces over a wheel whose axle is at `hub`; reach is (radius, width), arc_deg where it
## starts and ends from straight up, cut into `pieces`.
func guard(hub: Vector3, reach: Vector2, arc_deg: Vector2, color: Color, pieces := 3) -> void:
	var step := deg_to_rad(arc_deg.y - arc_deg.x) / pieces
	for i in pieces:
		var a := deg_to_rad(arc_deg.x) + step * (i + 0.5)
		var at := hub + Vector3(0, cos(a), sin(a)) * reach.x
		box(at, Vector3(reach.y, 0.14, reach.x * step * 1.12), color, Basis(Vector3.RIGHT, a))


## A lightning bolt in three convex slabs lying on a surface: `turn`'s Y is the way it faces, its Z the way the tip
## points.
func bolt(at: Vector3, turn: Basis, size: float) -> void:
	var pieces: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(-0.06, -0.76), Vector2(0.46, -0.76), Vector2(0.06, -0.14), Vector2(-0.46, 0.14)]),
		PackedVector2Array([Vector2(-0.46, 0.14), Vector2(0.06, -0.14), Vector2(0.46, -0.14), Vector2(-0.04, 0.14)]),
		PackedVector2Array([Vector2(-0.04, 0.14), Vector2(0.46, -0.14), Vector2(-0.26, 0.78)])]
	for piece in pieces:
		var low := PackedVector3Array()
		var high := PackedVector3Array()
		for p in piece:
			low.append(at + turn * (Vector3(p.x, -0.04, p.y) * size))
			high.append(at + turn * (Vector3(p.x, 0.06, p.y) * size))
		slab(low, high, YELLOW)
