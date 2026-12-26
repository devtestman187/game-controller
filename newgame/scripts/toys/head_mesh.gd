## An animal head's parts and its hat as shapes on a Mesher, in the units of a head of radius 1.
extends RefCounted

const Head := preload("res://scripts/toys/head.gd")
const Part := preload("res://scripts/toys/head_part.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## The ink outline's width on a head of radius 1: the toy's, taken back through the head's size.
const EDGE := Meshes.EDGE / Meshes.HEAD_R
## How much darker the parts are, and how much paler the face, as on today's toy.
const DEEPER := 0.2
const PALER := 0.45
## The trunk is a shade darker than the face, so that it reads against it.
const TRUNK_PALER := 0.28
## Corners round the trunk, and round its tip.
const TRUNK_SIDES := 8
const TIP_DETAIL := Vector2i(8, 4)
## The two creases across the trunk: half their reach round it, their thickness, and how far they lie over the skin.
const CREASE_REACH_DEG := 50.0
const CREASE_THICK := 0.018
const CREASE_STEPS := 4


static func color_of(paint: Part.Paint, color: Color) -> Color:
	match paint:
		Part.Paint.DEEP:
			return color.darkened(DEEPER)
		Part.Paint.OWN:
			return color
		Part.Paint.SKIN:
			return color.lightened(PALER)
		_:
			return Kit.WHITE


## The parts of the head that get the ink outline, without it.
static func add(m: Inked, head: Head, color: Color) -> void:
	for part in head.parts:
		m.ball(part.center, part.radii, color_of(part.paint, color), part.detail)
	if not head.trunk.is_empty():
		_trunk(m, head.trunk, color.lightened(TRUNK_PALER))


## The flat things laid on them, which get no outline.
static func add_details(m: Inked, head: Head, color: Color) -> void:
	for part in head.details:
		m.ball(part.center, part.radii, color_of(part.paint, color), part.detail)
	for ring in range(1, head.trunk.size() - 1):
		_crease(m, head.trunk, ring, color.darkened(DEEPER))


## This hat where this head wears it, without its outline. A name that is not a hat adds nothing, nor do the ears,
## which are the bear's own.
static func add_hat(m: Inked, head: Head, color: Color, hat_name: String) -> void:
	if hat_name == "ears" or not CarParts.PICKABLE_HATS.has(hat_name):
		return
	var from := m.corners()
	SpeedCars.add_hat(m, color, head.hat_swaps.get(hat_name, CarParts.worn(hat_name)))
	var moved: Transform3D = head.hat_moves.get(hat_name, Transform3D.IDENTITY)
	m.move(from, moved * Transform3D(Basis.IDENTITY, -SpeedCars.HEAD_AT))


## How high this hat reaches on this head; 0 with no hat.
static func hat_top(head: Head, color: Color, hat_name: String) -> float:
	var m := Inked.new()
	add_hat(m, head, color, hat_name)
	return m.top()


## The head's parts as they are drawn, outline and all, without the skull and the hat.
static func parts(head: Head, color: Color) -> ArrayMesh:
	var m := Inked.new()
	add(m, head, color)
	m.outline(EDGE)
	add_details(m, head, color)
	return m.mesh(Meshes.material())


## The hat alone, without its outline.
static func hat(head: Head, color: Color, hat_name: String) -> ArrayMesh:
	var m := Inked.new()
	add_hat(m, head, color, hat_name)
	return m.mesh(Meshes.material()) if m.corners() > 0 else ArrayMesh.new()


static func _middle(ring: Vector4) -> Vector3:
	return Vector3(ring.x, ring.y, ring.z)


## Which way the trunk runs at a ring, and which way its front looks there. It bends only up and down, so +X is
## always across it.
static func _along(path: Array[Vector4], ring: int) -> Vector3:
	var next := _middle(path[mini(ring + 1, path.size() - 1)])
	return (next - _middle(path[maxi(ring - 1, 0)])).normalized()


static func _round(path: Array[Vector4], ring: int, angle: float) -> Vector3:
	var front := _along(path, ring).cross(Vector3.RIGHT)
	return front * cos(angle) + Vector3.RIGHT * sin(angle)


static func _trunk(m: Inked, path: Array[Vector4], color: Color) -> void:
	for ring in path.size() - 1:
		for side in TRUNK_SIDES:
			var a := TAU * side / TRUNK_SIDES
			var b := TAU * (side + 1) / TRUNK_SIDES
			var n: PackedVector3Array = [_round(path, ring, a), _round(path, ring, b), _round(path, ring + 1, b),
				_round(path, ring + 1, a)]
			var low := _middle(path[ring])
			var high := _middle(path[ring + 1])
			var p: PackedVector3Array = [low + n[0] * path[ring].w, low + n[1] * path[ring].w,
				high + n[2] * path[ring + 1].w, high + n[3] * path[ring + 1].w]
			m.tri([p[0], p[1], p[2]], color, [n[0], n[1], n[2]])
			m.tri([p[0], p[2], p[3]], color, [n[0], n[2], n[3]])
	var tip := path[path.size() - 1]
	m.ball(_middle(tip), Vector3.ONE * tip.w, color, TIP_DETAIL)


static func _crease(m: Inked, path: Array[Vector4], ring: int, color: Color) -> void:
	var reach := deg_to_rad(CREASE_REACH_DEG)
	var far := path[ring].w + CREASE_THICK * 0.5
	var across := _along(path, ring) * CREASE_THICK
	for step in CREASE_STEPS:
		var a := _round(path, ring, lerpf(-reach, reach, float(step) / CREASE_STEPS))
		var b := _round(path, ring, lerpf(-reach, reach, float(step + 1) / CREASE_STEPS))
		var from := _middle(path[ring]) + a * far
		var to := _middle(path[ring]) + b * far
		m.tri([from - across, to - across, to + across], color, [a, b, b])
		m.tri([from - across, to + across, from + across], color, [a, b, a])
