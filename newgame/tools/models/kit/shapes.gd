## The blocks and balls most builders are made of. Each is placed by the mesher's place, part and marks.
extends RefCounted

const Mesher := preload("res://tools/models/kit/block_mesher.gd")


## A block seen from the front: at is (x from, x to, y from, y to), deep is (back, front). No face at the back.
static func relief(m: Mesher, at: Vector4, deep: Vector2, color: Color) -> void:
	m.prism([Vector2(at.x, at.z), Vector2(at.y, at.z), Vector2(at.y, at.w), Vector2(at.x, at.w)],
		Vector3(deep.x, deep.y, 0.35), color)


## A block seen from all sides.
static func box(m: Mesher, at: Vector4, deep: Vector2, color: Color) -> void:
	m.prism([Vector2(at.x, at.z), Vector2(at.y, at.z), Vector2(at.y, at.w), Vector2(at.x, at.w)],
		Vector3(deep.x, deep.y, 0.5), color, true)


## A faceted ball of radius r around at.
static func ball(m: Mesher, at: Vector3, r: float, color: Color) -> void:
	var was := m.place
	m.place = was * Transform3D(Basis.IDENTITY, at)
	m.lathe([Vector2(0, -r), Vector2(r * 0.75, -r * 0.65), Vector2(r, 0), Vector2(r * 0.75, r * 0.65),
		Vector2(0, r)], [color], 8, true)
	m.place = was
