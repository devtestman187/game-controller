## The shapes of the whale's fountain (the approved picture W2), in the fountain's own units: its pool, the toy whale
## with its face, the wind-up key, a drop of water and a ring on the water.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## The pool's half sizes on the ground, inside its stone rim, and the height of its water.
const POOL := Vector2(5.4, 3.15)
const WATER_Y := 0.55
const WHALE_RADII := Vector3(2.9, 2.55, 3.0)
## The whale's middle above the ground at rest.
const WHALE_HEIGHT := 2.2

const WATER := Color("#86d8e2")
const WATER_DEEP := Color("#6cc6d6")
const WATER_LIGHT := Color("#b4ecee")
const FOAM := Color("#f4ffff")
const DROP_EDGE := Color("#9adfe9")
const DROP_MIDDLE := Color("#d4f6f9")
const STONE := Color("#e6ddca")
const STONE_DARK := Color("#c3b8a2")
const SKIN := Color("#567693")
const PUPIL := Color("#232630")
const SMILE := Color("#2c3446")
const CHEEK := Color("#f29aa0")
const METAL := Color("#c9ced6")

## The shapes are only as fine as their size on the TV shows (the whale is some 160 px wide there), since every
## triangle costs it time. Each pair is (sides round, rings). A flat round shape takes this many sides for each unit
## of its width's half, within these limits.
const SIDES_A_UNIT := 12
const SIDES_MOST := 48
const BODY_DETAIL := Vector2i(28, 16)
## Rings of the body's egg made in one piece of work: about a millisecond on the PC.
const BODY_ROWS_A_PIECE := 2
## A drop's two rings of corners: how far out they stand and how far up and down, with the drop one unit long.
const DROP_RING := Vector2(0.48, 0.26)
## The rings of the key's loops: the whale's top, which passes just under the road behind, is one of them.
const KEY_RINGS := 14
## The smile: how many pieces its line has, the sides of the line, and its half thickness and its ends', in units.
const SMILE_PIECES := 12
const SMILE_SIDES := 6
const SMILE_UNITS := 0.13
const SMILE_END_UNITS := 0.17


## The paved ring, the stone rim with its joints, the water, and the light water round the whale's body. They lie in
## layers a hundredth apart or more, so that none flickers through another.
static func pool(m: Models.Mesher) -> void:
	m.disc(Vector3(0.45, 0.025, 0.3), POOL + Vector2(0.95, 0.65), Kit.GRASS.darkened(0.2), 48)
	m.disc(Vector3(0, 0.035, 0), POOL + Vector2(0.85, 0.62), Kit.PLAZA.lightened(0.1), 48)
	_sweep(m, POOL, [Vector2(0.55, 0.0), Vector2(0.55, 0.62), Vector2(0.4, 0.9), Vector2(0.05, 0.94),
		Vector2(-0.14, 0.78), Vector2(-0.18, WATER_Y)], STONE)
	for i in 16:
		var a := TAU * (i + 0.5) / 16.0
		var way := Vector3(cos(a) * (POOL.x + 0.22), 0.93, sin(a) * (POOL.y + 0.22))
		var lean := Vector3(cos(a) / POOL.x, 0, sin(a) / POOL.y).normalized()
		m.box(way, Vector3(0.62, 0.05, 0.09), STONE_DARK, Basis(Vector3.UP, atan2(-lean.z, lean.x)))
	m.disc(Vector3(0, WATER_Y, 0), POOL - Vector2(0.14, 0.14), WATER, 48)
	_sweep(m, POOL - Vector2(0.75, 0.75), [Vector2(0.62, WATER_Y + 0.012), Vector2(0.0, WATER_Y + 0.012)], WATER_DEEP)


## The band of light water where the body goes into the pool. It is wider than the body's cut at any height of the
## bob, so that the edge between them stays clean.
static func collar(m: Models.Mesher, middle: Vector3) -> void:
	var cut := sqrt(1.0 - pow((WHALE_HEIGHT - WATER_Y) / WHALE_RADII.y, 2.0))
	var round_body := Vector2(WHALE_RADII.x, WHALE_RADII.z) * cut
	_sweep(m, round_body,[Vector2(0.42, WATER_Y + 0.024), Vector2(-0.2, WATER_Y + 0.025)], WATER_LIGHT,
		Vector3(middle.x, 0, middle.z))


## The whale about its own middle, facing +z, in short pieces of work which append to `m` in this order.
static func body_pieces(m: Models.Mesher) -> Array[Callable]:
	var out: Array[Callable] = []
	for from in range(0, BODY_DETAIL.y, BODY_ROWS_A_PIECE):
		out.append(_body_egg.bind(m, from, mini(from + BODY_ROWS_A_PIECE, BODY_DETAIL.y)))
	for side: float in [-1.0, 1.0]:
		out.append(_side_of_face.bind(m, side))
	out.append_array([_smile.bind(m), _tail.bind(m), _spout_hole.bind(m)])
	return out


## The whole whale at once.
static func body(m: Models.Mesher) -> void:
	for piece in body_pieces(m):
		piece.call()


# An eye, the cheek under it and a flipper resting on the water.
static func _side_of_face(m: Models.Mesher, side: float) -> void:
	_eye(m, side)
	var cheek := Vector3(side * 0.7, 0.28, 0.66)
	_egg(m, Transform3D(_facing(cheek), on_skin(cheek)), Vector3(0.42, 0.27, 0.12), CHEEK, Vector2i(12, 6))
	var fin := Basis(Vector3.BACK, -side * 0.3) * Basis(Vector3.UP, side * 0.35)
	_egg(m, Transform3D(fin, Vector3(side * 2.85, -1.55, 0.5)), Vector3(1.25, 0.3, 0.7), SKIN.darkened(0.06),
		Vector2i(14, 7))


static func _spout_hole(m: Models.Mesher) -> void:
	_egg(m, _upright(on_skin(Vector3(0, 0.95, -0.12))), Vector3(0.55, 0.14, 0.5), SKIN.darkened(0.25),
		Vector2i(12, 4))


## A point on the whale's skin in the direction u from its middle, `out` units off it.
static func on_skin(u: Vector3, out := 0.0) -> Vector3:
	var n := u.normalized()
	return n * WHALE_RADII + (n / WHALE_RADII).normalized() * out


## The wind-up key, the cars' own shape, standing on its stem at the origin.
static func key(m: Models.Mesher) -> void:
	m.cylinder(Vector3(0, 0.75, 0), Vector3(0.27, 0.27, 1.7), METAL, 12)
	for x: float in [-0.82, 0.82]:
		_egg(m, _upright(Vector3(x, 1.85, 0)), Vector3(0.85, 0.66, 0.26), METAL, Vector2i(10, KEY_RINGS))
		_egg(m, _upright(Vector3(x * 1.08, 1.85, 0)), Vector3(0.34, 0.25, 0.3), METAL.darkened(0.3), Vector2i(10, 6))


## A drop of water, one unit across: painted, not lit, with a darker edge, so that a stream of them runs together.
## It is white, with its edge as a shade: each drop's own color paints it.
static func drop(m: Models.Mesher) -> void:
	# 32 triangles, up to 96 of them in one picture: eight straight sides along its way, so that the darker edges of a
	# stream's drops run on as lines, and a point at each end.
	var shade := Color(DROP_EDGE.r / DROP_MIDDLE.r, DROP_EDGE.g / DROP_MIDDLE.g, DROP_EDGE.b / DROP_MIDDLE.b)
	var high := Vector3(0, 0.5, 0)
	for s in 8:
		var one := Vector3(cos(TAU * s / 8), 0, sin(TAU * s / 8)) * DROP_RING.x
		var two := Vector3(cos(TAU * (s + 1) / 8), 0, sin(TAU * (s + 1) / 8)) * DROP_RING.x
		var up := Vector3(0, DROP_RING.y, 0)
		var color := shade if absf((one + two).normalized().x) > 0.62 else Color.WHITE
		for corners: PackedVector3Array in [[one - up, one + up, two + up], [one - up, two + up, two - up]]:
			m.tri(corners, color, corners)
		# The ends stay light, so that a drop seen from above shows no dark wedge to its middle.
		for corners: PackedVector3Array in [[one + up, high, two + up], [one - up, two - up, -high]]:
			m.tri(corners, Color.WHITE, corners)


## A flat ring of foam of radius 1.
static func ring(m: Models.Mesher) -> void:
	_sweep(m, Vector2.ONE, [Vector2(0.09, 0.0), Vector2(0.0, 0.03), Vector2(-0.09, 0.0)], FOAM)


static func _eye(m: Models.Mesher, side: float) -> void:
	var eye := Vector3(side * 0.43, 0.62, 0.66)
	var turn := _facing(eye)
	_egg(m, Transform3D(turn, on_skin(eye)), Vector3(0.62, 0.72, 0.24), Kit.WHITE, Vector2i(14, 8))
	var pupil := on_skin(eye, 0.2) + turn * Vector3(-side * 0.07, -0.04, 0)
	_egg(m, Transform3D(turn, pupil), Vector3(0.39, 0.47, 0.14), PUPIL, Vector2i(10, 7))
	var glint := on_skin(eye, 0.33) + turn * Vector3(0.07, 0.13, 0)
	_egg(m, Transform3D(turn, glint), Vector3(0.15, 0.15, 0.06), Kit.WHITE, Vector2i(8, 4))


# The smile: one round line along the face, with a thicker dot at each end.
static func _smile(m: Models.Mesher) -> void:
	var line := PackedVector3Array()
	for i in SMILE_PIECES + 1:
		var t := 2.0 * i / SMILE_PIECES - 1.0
		line.append(on_skin(Vector3(t * 0.42, 0.2 + 0.2 * t * t, 0.88), 0.02))
	var rounds: Array[PackedVector3Array] = []
	for i in line.size():
		var along := (line[mini(i + 1, SMILE_PIECES)] - line[maxi(i - 1, 0)]).normalized()
		var up := along.cross(Vector3.BACK).normalized()
		var out := PackedVector3Array()
		for s in SMILE_SIDES:
			out.append(up.rotated(along, TAU * s / SMILE_SIDES))
		rounds.append(out)
	for i in SMILE_PIECES:
		for s in SMILE_SIDES:
			var t := (s + 1) % SMILE_SIDES
			var n := PackedVector3Array([rounds[i][s], rounds[i + 1][s], rounds[i + 1][t], rounds[i][t]])
			var at := PackedVector3Array([line[i], line[i + 1], line[i + 1], line[i]])
			var p := PackedVector3Array()
			for k in 4:
				p.append(at[k] + n[k] * SMILE_UNITS)
			m.tri([p[0], p[1], p[2]], SMILE, [n[0], n[1], n[2]])
			m.tri([p[0], p[2], p[3]], SMILE, [n[0], n[2], n[3]])
	for end: Vector3 in [line[0], line[SMILE_PIECES]]:
		m.ball(end, Vector3.ONE * SMILE_END_UNITS, SMILE, Vector2i(8, 5))


# The tail, up out of the water behind.
static func _tail(m: Models.Mesher) -> void:
	var root := Vector3(0.9, -0.3, -3.0)
	var lean := Basis(Vector3.BACK, -0.55) * Basis(Vector3.RIGHT, -0.35)
	_egg(m, Transform3D(lean, root), Vector3(0.55, 1.5, 0.55), SKIN, Vector2i(12, 8))
	for side: float in [-1.0, 1.0]:
		var fluke := Transform3D(Basis(Vector3.BACK, side * 0.45), root + Vector3(0.75 + side * 0.75, 1.6, -0.45))
		_egg(m, fluke, Vector3(1.05, 0.55, 0.26), SKIN, Vector2i(16, 8))


# Outward from the skin at u, as a basis whose z looks out.
static func _facing(u: Vector3) -> Basis:
	return Basis.looking_at(-(u.normalized() / WHALE_RADII).normalized(), Vector3.UP)


# How high on the body the cream belly reaches, on the unit ball: a chin and bib up to the smile in front, sinking
# smoothly to a low line round the back.
static func _belly_line(u: Vector3) -> float:
	return lerpf(-0.55, 0.3 - 0.75 * u.x * u.x, smoothstep(-0.1, 0.45, u.z))


static func _unit(down: float, around: float) -> Vector3:
	return Vector3(sin(down) * cos(around), cos(down), sin(down) * sin(around))


# The rings `from` up to, not with, `to` of the body's egg. A triangle that the belly's line crosses is cut along it,
# so the edge has no saw teeth.
static func _body_egg(m: Models.Mesher, from: int, to: int) -> void:
	var detail := BODY_DETAIL
	for r in range(from, to):
		for s in detail.x:
			var u := PackedVector3Array()
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				u.append(_unit(PI * (r + k.y) / detail.y, TAU * (s + k.x) / detail.x))
			if r > 0:
				_cut_tri(m, [u[0], u[1], u[2]])
			if r < detail.y - 1:
				_cut_tri(m, [u[0], u[2], u[3]])


static func _cut_tri(m: Models.Mesher, u: PackedVector3Array) -> void:
	var below := PackedVector3Array()
	var above := PackedVector3Array()
	for i in 3:
		var a := u[i]
		var b := u[(i + 1) % 3]
		var high_a := a.y - _belly_line(a)
		var high_b := b.y - _belly_line(b)
		if high_a < 0.0:
			below.append(a)
		else:
			above.append(a)
		if (high_a < 0.0) != (high_b < 0.0):
			var at := a.lerp(b, high_a / (high_a - high_b))
			below.append(at)
			above.append(at)
	_fan(m, below, Kit.CREAM)
	_fan(m, above, SKIN)


static func _fan(m: Models.Mesher, u: PackedVector3Array, color: Color) -> void:
	for i in range(1, u.size() - 1):
		var p := PackedVector3Array()
		var n := PackedVector3Array()
		for one: Vector3 in [u[0], u[i], u[i + 1]]:
			p.append(one * WHALE_RADII)
			n.append((one / WHALE_RADII).normalized())
		m.tri(p, color, n)


static func _upright(at: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, at)


# An egg of one color, turned and placed by `place`.
static func _egg(m: Models.Mesher, place: Transform3D, radii: Vector3, color: Color, detail: Vector2i) -> void:
	for r in detail.y:
		for s in detail.x:
			var p := PackedVector3Array()
			var n := PackedVector3Array()
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var unit := _unit(PI * (r + k.y) / detail.y, TAU * (s + k.x) / detail.x)
				p.append(place * (unit * radii))
				n.append((place.basis * (unit / radii)).normalized())
			if r > 0:
				m.tri([p[0], p[1], p[2]], color, [n[0], n[1], n[2]])
			if r < detail.y - 1:
				m.tri([p[0], p[2], p[3]], color, [n[0], n[2], n[3]])


# A ring-shaped side: the profile's points (out from the ellipse, height) swept round the ellipse about `at`.
static func _sweep(m: Models.Mesher, base: Vector2, profile: PackedVector2Array, color: Color,
		at := Vector3.ZERO) -> void:
	var segments := clampi(ceili(base.x * SIDES_A_UNIT), SIDES_A_UNIT, SIDES_MOST)
	for k in profile.size() - 1:
		var p := profile[k]
		var q := profile[k + 1]
		var d := (q - p).normalized()
		var out := Vector2(d.y, -d.x)
		for i in segments:
			var a := TAU * i / segments
			var b := TAU * (i + 1) / segments
			var from := Vector3(cos(a) * out.x, out.y, sin(a) * out.x).normalized()
			var to := Vector3(cos(b) * out.x, out.y, sin(b) * out.x).normalized()
			var low_a := at + Vector3(cos(a) * (base.x + p.x), p.y, sin(a) * (base.y + p.x))
			var low_b := at + Vector3(cos(b) * (base.x + p.x), p.y, sin(b) * (base.y + p.x))
			var high_a := at + Vector3(cos(a) * (base.x + q.x), q.y, sin(a) * (base.y + q.x))
			var high_b := at + Vector3(cos(b) * (base.x + q.x), q.y, sin(b) * (base.y + q.x))
			m.tri([low_a, low_b, high_b], color, [from, to, to])
			m.tri([low_a, high_b, high_a], color, [from, to, from])
