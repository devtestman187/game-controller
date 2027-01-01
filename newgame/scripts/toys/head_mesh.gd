## An animal head's parts and its hat as shapes on a Mesher, in the units of a head of radius 1.
extends RefCounted

const Head := preload("res://scripts/toys/head.gd")
const Part := preload("res://scripts/toys/head_part.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Loft := preload("res://scripts/loft.gd")

## The ink outline's width on a head of radius 1: the toy's, taken back through the head's size.
const EDGE := Meshes.EDGE / Meshes.HEAD_R
## How much darker the parts are, and how much paler the face, as on today's toy.
const DEEPER := 0.2
const PALER := 0.45
## The bear's snout is paler still, so that it shows on the face.
const PALEST := 0.72
## The trunk is a shade darker than the face, so that it reads against it.
const TRUNK_PALER := 0.18
## The pink inside the ears and of the small noses, as in the drawing.
const PINK := Color("#f3a3b1")
## How much a flat shape's corners lean forward or back against outward: the roundness of its faces.
const ROUNDING := 0.7
## Corners round the trunk, round the ink skin over it, and round its tip and the tip's ink.
const TRUNK_SIDES := 10
const HULL_SIDES := 8
const TIP_DETAIL := Vector2i(8, 4)
const HULL_TIP_DETAIL := Vector2i(8, 3)
## How much of the ink's width the trunk has at each ring from its root: it fades in, so that no line crosses the face
## where the trunk grows out of it.
const TRUNK_INK: Array[float] = [0.0, 0.8]
## The corners of the ink round the trunk's tip, and how far the ink reaches in under the skin, so that no gap shows.
const TIP_INK_STEPS := 8
const INK_UNDER := 0.02
## The rings that have a soft crease across them.
const CREASE_RINGS: Array[int] = [1, 2, 3]
## The creases across the trunk: half their reach round it, their thickness, and how far they lie over the skin.
const CREASE_REACH_DEG := 50.0
const CREASE_THICK := 0.018
const CREASE_STEPS := 4

## hat_top()'s heights by animal and hat: the whole hat is built to learn one.
static var _tops: Dictionary[String, float] = {}


static func color_of(paint: Part.Paint, color: Color) -> Color:
	match paint:
		Part.Paint.DEEP:
			return color.darkened(DEEPER)
		Part.Paint.SKIN:
			return color.lightened(PALER)
		Part.Paint.PALE:
			return color.lightened(PALEST)
		Part.Paint.INK:
			return Kit.INK
		Part.Paint.PINK:
			return PINK
		_:
			return Kit.WHITE


## The parts of the head that get the ink outline, without it. `shares` cuts them into that many runs, of which this
## adds run `share`, for who has a picture to spare for only part of them.
static func add(m: Inked, head: Head, color: Color, share := 0, shares := 1) -> void:
	var count := head.parts.size()
	@warning_ignore("integer_division")
	for i in range(count * share / shares, count * (share + 1) / shares):
		_part(m, head.parts[i], color_of(head.parts[i].paint, color))


## What gets no outline: the flat things laid on the parts, and the trunk, which draws its own.
static func add_details(m: Inked, head: Head, color: Color) -> void:
	for part in head.details:
		_part(m, part, color_of(part.paint, color))
	if head.trunk.is_empty():
		return
	_trunk(m, head.trunk, color.lightened(TRUNK_PALER))
	_trunk_ink(m, head.trunk)
	_trunk_skin(m, head.trunk)
	for ring in CREASE_RINGS:
		_crease(m, head.trunk, ring, color.darkened(DEEPER))


## A ball with its poles front and back, so that its corners round are the outline seen from the front.
static func _egg(m: Inked, part: Part, color: Color) -> void:
	var from := m.corners()
	m.ball(Vector3.ZERO, Vector3(part.radii.x, part.radii.z, part.radii.y), color, part.detail)
	m.move(from, Transform3D(Basis(Vector3.BACK, part.turn) * Basis(Vector3.RIGHT, PI / 2.0), part.center))


static func _part(m: Inked, part: Part, color: Color) -> void:
	if not part.rings.is_empty():
		Loft.skin(m, part.rings, color)
	elif part.rim.is_empty():
		_egg(m, part, color)
	else:
		_flat(m, part, color)


## A flat shape: a face in front, one behind and the edge between. The corners' normals lean outward, so that the
## faces look rounded and the ink round them has no gaps.
static func _flat(m: Inked, part: Part, color: Color) -> void:
	var count := part.rim.size()
	var out := PackedVector3Array()
	for i in count:
		var along := part.rim[(i + 1) % count] - part.rim[(i + count - 1) % count]
		var way := along.orthogonal().normalized()
		if way.dot(part.rim[i] - Vector2(part.center.x, part.center.y)) < 0.0:
			way = -way
		out.append(Vector3(way.x, way.y, 0))
	for facing: float in [1.0, -1.0]:
		_face(m, part, out, facing, color)
	for i in count:
		var j := (i + 1) % count
		var n: PackedVector3Array = [_lean(out[i], 1.0), _lean(out[j], 1.0), _lean(out[j], -1.0), _lean(out[i], -1.0)]
		var p: PackedVector3Array = [_corner(part, part.rim[i], 1.0), _corner(part, part.rim[j], 1.0),
			_corner(part, part.rim[j], -1.0), _corner(part, part.rim[i], -1.0)]
		m.tri([p[0], p[1], p[2]], color, [n[0], n[1], n[2]])
		m.tri([p[0], p[2], p[3]], color, [n[0], n[2], n[3]])


## One of a flat shape's faces, a fan from its middle. A draped one has a ring halfway, to bend over the skull.
static func _face(m: Inked, part: Part, out: PackedVector3Array, facing: float, color: Color) -> void:
	var middle := Vector2(part.center.x, part.center.y)
	var centre := _corner(part, middle, facing)
	var ahead := Vector3(0, 0, facing)
	var count := part.rim.size()
	for i in count:
		var j := (i + 1) % count
		var a := _corner(part, part.rim[i], facing)
		var b := _corner(part, part.rim[j], facing)
		var na := _lean(out[i], facing)
		var nb := _lean(out[j], facing)
		if not part.drape:
			m.tri([centre, a, b], color, [ahead, na, nb])
			continue
		var c := _corner(part, middle.lerp(part.rim[i], 0.5), facing)
		var d := _corner(part, middle.lerp(part.rim[j], 0.5), facing)
		m.tri([centre, c, d], color, [ahead, ahead, ahead])
		m.tri([c, a, b], color, [ahead, na, nb])
		m.tri([c, b, d], color, [ahead, nb, ahead])


static func _corner(part: Part, at: Vector2, facing: float) -> Vector3:
	return Vector3(at.x, at.y, part.front_at(at) + part.radii.z * facing)


static func _lean(way: Vector3, facing: float) -> Vector3:
	return (way + Vector3(0, 0, facing * ROUNDING)).normalized()


## This hat where this head wears it, without its outline; the cap may be named as it is worn, and the bow and the
## party hat as they go under a crown. A name that is not a hat adds nothing, nor do the ears, which are the bear's own.
static func add_hat(m: Inked, head: Head, color: Color, named: String) -> void:
	var hat_name := "cap" if named == CarParts.CAP_SIDE else named
	if not CarParts.PICKABLE_HATS.has(hat_name) and not hat_name in [CarParts.BOW_SIDE, CarParts.PARTY_CENTERED]:
		return
	var from := m.corners()
	var centered := hat_name == CarParts.PARTY_CENTERED
	SpeedCars.add_hat(m, color, "party" if centered else CarParts.worn(hat_name))
	var moved: Transform3D = head.hat_moves.get(hat_name, Transform3D.IDENTITY)
	m.move(from, moved * Transform3D(Basis.IDENTITY, -SpeedCars.HEAD_AT))


## How high this hat reaches on this head, in any color; 0 with no hat.
static func hat_top(head: Head, color: Color, hat_name: String) -> float:
	var key := "%s %s" % [head.animal, hat_name]
	if not _tops.has(key):
		var m := Inked.new()
		add_hat(m, head, color, hat_name)
		_tops[key] = m.top()
	return _tops[key]


static func _middle(ring: Vector4) -> Vector3:
	return Vector3(ring.x, ring.y, ring.z)


## Which way the trunk runs at a ring.
static func _along(path: Array[Vector4], ring: int) -> Vector3:
	var next := _middle(path[mini(ring + 1, path.size() - 1)])
	return (next - _middle(path[maxi(ring - 1, 0)])).normalized()


## The way out of the trunk at a ring, `angle` round it from its front, however it bends.
static func _round(path: Array[Vector4], ring: int, angle: float) -> Vector3:
	var along := _along(path, ring)
	var front := (Vector3.BACK - along * along.z).normalized()
	return front * cos(angle) + front.cross(along) * sin(angle)


static func _trunk(m: Inked, path: Array[Vector4], color: Color) -> void:
	for ring in path.size() - 1:
		var low := _middle(path[ring])
		var high := _middle(path[ring + 1])
		for side in TRUNK_SIDES:
			var a := TAU * side / TRUNK_SIDES
			var b := TAU * (side + 1) / TRUNK_SIDES
			var n: PackedVector3Array = [_round(path, ring, a), _round(path, ring, b), _round(path, ring + 1, b),
				_round(path, ring + 1, a)]
			var p: PackedVector3Array = [low + n[0] * path[ring].w, low + n[1] * path[ring].w,
				high + n[2] * path[ring + 1].w, high + n[3] * path[ring + 1].w]
			m.tri([p[0], p[1], p[2]], color, [n[0], n[1], n[2]])
			m.tri([p[0], p[2], p[3]], color, [n[0], n[2], n[3]])
	var tip := path[path.size() - 1]
	m.ball(_middle(tip), Vector3.ONE * tip.w, color, TIP_DETAIL)


## The trunk's line from the side: a second skin facing inward, as the other parts have. From the front it sinks into
## the face, where the ribbons of _trunk_ink are the line. The thin root has none.
static func _trunk_skin(m: Inked, path: Array[Vector4]) -> void:
	for ring in range(1, path.size() - 1):
		var low := _middle(path[ring])
		var high := _middle(path[ring + 1])
		for side in HULL_SIDES:
			var a := TAU * side / HULL_SIDES
			var b := TAU * (side + 1) / HULL_SIDES
			var n: PackedVector3Array = [_round(path, ring, a), _round(path, ring, b), _round(path, ring + 1, b),
				_round(path, ring + 1, a)]
			var wide := Vector2(path[ring].w + _ink_at(ring), path[ring + 1].w + _ink_at(ring + 1))
			var p: PackedVector3Array = [low + n[0] * wide.x, low + n[1] * wide.x, high + n[2] * wide.y,
				high + n[3] * wide.y]
			m.tri([p[0], p[1], p[2]], Inked.EDGE_INK, [-n[0], -n[1], -n[2]])
			m.tri([p[0], p[2], p[3]], Inked.EDGE_INK, [-n[0], -n[2], -n[3]])
	var tip := path[path.size() - 1]
	var from := m.corners()
	m.ball(Vector3.ZERO, Vector3.ONE * (tip.w + EDGE), Inked.EDGE_INK, HULL_TIP_DETAIL)
	m.turn_inward(from)
	m.move(from, Transform3D(Basis.IDENTITY, _middle(tip)))


## The trunk's line from the front: flat ribbons at its widest, along both sides and round the tip.
static func _trunk_ink(m: Inked, path: Array[Vector4]) -> void:
	for ring in path.size() - 1:
		for side: float in [-1.0, 1.0]:
			_strip(m, path[ring], path[ring + 1], [_across(path, ring) * side, _across(path, ring + 1) * side],
				Vector2(_ink_at(ring), _ink_at(ring + 1)))
	var last := path.size() - 1
	var on := _along(path, last)
	var across := _across(path, last)
	for step in TIP_INK_STEPS:
		var a := PI * step / TIP_INK_STEPS
		var b := PI * (step + 1) / TIP_INK_STEPS
		_strip(m, path[last], path[last], [across * cos(a) + on * sin(a), across * cos(b) + on * sin(b)],
			Vector2(EDGE, EDGE))


## The way across the trunk at a ring, square to the look from the front.
static func _across(path: Array[Vector4], ring: int) -> Vector3:
	return _round(path, ring, PI / 2.0)


## A flat piece of line outside the skin of two of the trunk's rings, the ways out `ways`, `wide` at each end; seen
## from both its sides.
static func _strip(m: Inked, low: Vector4, high: Vector4, ways: PackedVector3Array, wide: Vector2) -> void:
	var from := _middle(low)
	var to := _middle(high)
	var p: PackedVector3Array = [from + ways[0] * (low.w - INK_UNDER), to + ways[1] * (high.w - INK_UNDER),
		to + ways[1] * (high.w + wide.y), from + ways[0] * (low.w + wide.x)]
	var flat := (ways[0] + ways[1]).cross(to - from + ways[1] - ways[0]).normalized()
	for facing: float in [-1.0, 1.0]:
		var n := flat * facing
		m.tri([p[0], p[1], p[2]], Inked.EDGE_INK, [n, n, n])
		m.tri([p[0], p[2], p[3]], Inked.EDGE_INK, [n, n, n])


static func _ink_at(ring: int) -> float:
	return EDGE * (TRUNK_INK[ring] if ring < TRUNK_INK.size() else 1.0)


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
