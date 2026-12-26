## What the angel face puts on the body: a golden halo over the head and hat, and two small white wings on the back.
extends RefCounted

const Inked := preload("res://scripts/shape/worker_skin.gd")
const Kit := preload("res://scripts/speed_kit.gd")

const GOLD := Color("#ffd34d")
## The halo, in the units of a head of radius 1: the ring's reach and thickness, its gap over a hat, how far it tips
## toward the face so that it reads from above, and its corners round and across.
const HALO_REACH := 0.55
const HALO_THICK := 0.075
const HALO_GAP := 0.27
const HALO_TIP_DEG := 12.0
const HALO_ROUND := 24
const HALO_ACROSS := 4
## One wing's three eggs in the body's units, the right one: middle and size.
const WING_AT: Array[Vector3] = [Vector3(2.9, 3.9, -1.0), Vector3(3.8, 4.55, -1.15), Vector3(2.75, 3.0, -1.05)]
const WING_SIZE: Array[Vector3] = [Vector3(1.15, 0.9, 0.45), Vector3(0.9, 0.72, 0.4), Vector3(0.85, 0.68, 0.4)]
## Corners round as seen from behind, and rings from front to back.
const WING_DETAIL := Vector2i(16, 2)


## The two wings, `back` further behind and `drop` lower than their usual place.
static func wings(m: Inked, back := 0.0, drop := 0.0) -> void:
	for side: float in [-1.0, 1.0]:
		for i in WING_AT.size():
			var from := m.corners()
			var size := WING_SIZE[i]
			m.ball(Vector3.ZERO, Vector3(size.x, size.z, size.y), Kit.WHITE, WING_DETAIL)
			var at := WING_AT[i] * Vector3(side, 1, 1) + Vector3(0, -drop, -back)
			m.move(from, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at))


## The halo of a head whose own halo height is `usual`, with a hat reaching up to `hat_top`.
static func halo(m: Inked, usual: float, hat_top: float) -> void:
	var middle := Vector3(0, maxf(usual, hat_top + HALO_GAP), 0)
	var tip := Basis(Vector3.RIGHT, deg_to_rad(HALO_TIP_DEG))
	for i in HALO_ROUND:
		for j in HALO_ACROSS:
			var p := PackedVector3Array()
			var n := PackedVector3Array()
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var round_a := TAU * (i + k.x) / HALO_ROUND
				var across := TAU * (j + k.y) / HALO_ACROSS
				var out := Vector3(cos(round_a), 0, sin(round_a))
				var normal := out * cos(across) + Vector3.UP * sin(across)
				p.append(middle + tip * (out * HALO_REACH + normal * HALO_THICK))
				n.append(tip * normal)
			m.tri([p[0], p[1], p[2]], GOLD, [n[0], n[1], n[2]])
			m.tri([p[0], p[2], p[3]], GOLD, [n[0], n[2], n[3]])
