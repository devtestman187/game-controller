## The faces of the toy that carries the pieces, on a head of radius 1 (worker_meshes puts it there). A face is one
## mesh, made once for every toy and swapped for another; no face is sad.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Step := preload("res://scripts/town/town_step.gd")

enum Face { CALM, CURIOUS, FOCUSED, STRAINING, TURNING, DELIGHTED, OOPS, CHEERING, BLINK }

const PINK := Color("#f28b8b")
## Cheeks when it is hard work, or a surprise.
const FLUSH := Color("#ee5a5a")
const DEEP_PINK := Color("#a8324a")
## The head is this much lower than wide, as speed_cars' skull.
const SKULL_HIGH := 0.95
## Segments of an oval, and of a small one such as a stroke's round end.
const OVAL_SEGMENTS := 14
const CAP_SEGMENTS := 6
const SMALL := 0.08

static var _built: Dictionary[int, ArrayMesh] = {}
static var _away: ArrayMesh
static var _paint: StandardMaterial3D


static func forget() -> void:
	_built.clear()
	_away = null


## What is still to be built: the faces, two to a step.
static func steps() -> Array[Step]:
	var out: Array[Step] = []
	for first in range(0, Face.size(), 2):
		if not _built.has(first):
			out.append(Step.new("worker faces", _two.bind(first)))
	if _away == null:
		out.append(Step.new("worker faces", away_mesh))
	return out


static func mesh(face: int) -> ArrayMesh:
	if not _built.has(face):
		var m := Models.Mesher.new()
		_eyes(m, face)
		_mouth(m, face)
		_cheeks(m, face)
		_built[face] = m.mesh(_material())
	return _built[face]


## The calm face of a toy whose player is away: no pink, nothing but gray and ink.
static func away_mesh() -> ArrayMesh:
	if _away == null:
		var m := Models.Mesher.new()
		_eyes(m, Face.CALM)
		_mouth(m, Face.CALM)
		_away = m.mesh(_material())
	return _away


static func _two(first: int) -> void:
	for face in range(first, mini(first + 2, Face.size())):
		mesh(face)


static func _material() -> StandardMaterial3D:
	if _paint == null:
		_paint = Kit.new().material
	return _paint


## The point of the skull seen at (x, y), `out` in front of it.
static func _on(x: float, y: float, out: float) -> Vector3:
	var z := SKULL_HIGH * sqrt(maxf(0.0, 1.0 - x * x - pow(y / SKULL_HIGH, 2.0)))
	return Vector3(x, y, z + out)


## A flat oval lying on the skull.
static func _oval(m: Models.Mesher, at: Vector2, size: Vector2, color: Color, out: float) -> void:
	var segments := CAP_SEGMENTS if maxf(size.x, size.y) < SMALL else OVAL_SEGMENTS
	var middle := _on(at.x, at.y, 0.0)
	var normal := middle.normalized()
	var turn := Basis(Quaternion(Vector3.BACK, normal))
	var centre := middle + normal * out
	var last := centre + turn * Vector3(size.x, 0, 0)
	for i in range(1, segments + 1):
		var a := TAU * i / segments
		var next := centre + turn * Vector3(cos(a) * size.x, sin(a) * size.y, 0)
		m.tri([centre, last, next], color, [normal, normal, normal])
		last = next


## A line with round ends over the skull, through these points.
static func _stroke(m: Models.Mesher, points: PackedVector2Array, thick: float, color := Kit.INK,
		out := 0.07) -> void:
	for i in points.size():
		_oval(m, points[i], Vector2.ONE * thick, color, out)
		if i == 0:
			continue
		var side := (points[i] - points[i - 1]).orthogonal().normalized() * thick
		var a := points[i - 1]
		var b := points[i]
		var n: PackedVector3Array = [_on(a.x, a.y, 0).normalized(), _on(b.x, b.y, 0).normalized()]
		m.tri([_on(a.x + side.x, a.y + side.y, out), _on(b.x + side.x, b.y + side.y, out),
			_on(b.x - side.x, b.y - side.y, out)], color, [n[0], n[1], n[1]])
		m.tri([_on(a.x + side.x, a.y + side.y, out), _on(b.x - side.x, b.y - side.y, out),
			_on(a.x - side.x, a.y - side.y, out)], color, [n[0], n[1], n[0]])


static func _cheeks(m: Models.Mesher, face: int) -> void:
	var color := PINK
	var size := Vector2(0.14, 0.09)
	if face == Face.STRAINING:
		color = FLUSH
		size = Vector2(0.24, 0.15)
	elif face == Face.OOPS:
		color = FLUSH
		size = Vector2(0.2, 0.12)
	for s: float in [-1.0, 1.0]:
		_oval(m, Vector2(s * 0.6, -0.2), size, color, 0.04)


static func _eyes(m: Models.Mesher, face: int) -> void:
	for s: float in [-1.0, 1.0]:
		var e := Vector2(s * 0.34, 0.1)
		match face:
			Face.CALM, Face.FOCUSED:
				_oval(m, e, Vector2(0.14, 0.2 if face == Face.CALM else 0.15), Kit.INK, 0.06)
				_oval(m, e + Vector2(0.04, 0.06), Vector2(0.05, 0.055), Kit.WHITE, 0.09)
				if face == Face.FOCUSED:
					_stroke(m, [Vector2(s * 0.55, 0.43), Vector2(s * 0.17, 0.31)], 0.06)
			Face.CURIOUS:
				_wide_eye(m, e, Vector2(0.2, 0.25), e + Vector2(0.06, 0.02))
				_stroke(m, [Vector2(s * 0.5, 0.45 + s * 0.04), Vector2(s * 0.34, 0.54 + s * 0.04),
					Vector2(s * 0.18, 0.47 + s * 0.04)], 0.04)
			Face.STRAINING:
				# > < screwed shut.
				_stroke(m, [e + Vector2(s * 0.17, 0.16), e + Vector2(-s * 0.12, 0.0),
					e + Vector2(s * 0.17, -0.13)], 0.072)
				_stroke(m, [Vector2(s * 0.57, 0.44), Vector2(s * 0.16, 0.34)], 0.065)
			Face.TURNING:
				_wide_eye(m, e, Vector2(0.18, 0.22), e + Vector2(0.05, 0.07))
				_stroke(m, [Vector2(s * 0.48, 0.45), Vector2(s * 0.2, 0.45 + s * 0.04)], 0.04)
			Face.DELIGHTED:
				_stroke(m, [e + Vector2(-0.17, -0.07), e + Vector2(-0.08, 0.08), e + Vector2(0, 0.11),
					e + Vector2(0.08, 0.08), e + Vector2(0.17, -0.07)], 0.07)
			Face.OOPS:
				_wide_eye(m, e, Vector2(0.21, 0.25), e)
				_stroke(m, [Vector2(s * 0.48, 0.52), Vector2(s * 0.22, 0.58)], 0.035)
			Face.CHEERING:
				_oval(m, e, Vector2(0.19, 0.23), Kit.INK, 0.06)
				_oval(m, e + Vector2(0.06, 0.08), Vector2(0.075, 0.085), Kit.WHITE, 0.09)
				_oval(m, e + Vector2(-0.06, -0.08), Vector2(0.045, 0.05), Kit.WHITE, 0.09)
				_stroke(m, [Vector2(s * 0.5, 0.48), Vector2(s * 0.34, 0.55), Vector2(s * 0.2, 0.49)], 0.04)
			Face.BLINK:
				_stroke(m, [e + Vector2(-0.14, 0), e + Vector2(0.14, 0)], 0.055)


## A round white eye with an ink rim and its pupil at `look`.
static func _wide_eye(m: Models.Mesher, at: Vector2, size: Vector2, look: Vector2) -> void:
	_oval(m, at, size + Vector2.ONE * 0.04, Kit.INK, 0.05)
	_oval(m, at, size, Kit.WHITE, 0.07)
	_oval(m, look, size * 0.48, Kit.INK, 0.09)


static func _mouth(m: Models.Mesher, face: int) -> void:
	match face:
		Face.CALM, Face.BLINK:
			_stroke(m, [Vector2(-0.2, -0.3), Vector2(-0.1, -0.39), Vector2(0, -0.42), Vector2(0.1, -0.39),
				Vector2(0.2, -0.3)], 0.05)
		Face.CURIOUS:
			_oval(m, Vector2(0.03, -0.37), Vector2(0.11, 0.09), Kit.INK, 0.06)
		Face.FOCUSED:
			_stroke(m, [Vector2(-0.15, -0.37), Vector2(0.15, -0.35)], 0.055)
		Face.STRAINING:
			# Gritted teeth: a wide white box with a dark rim and bars.
			_oval(m, Vector2(0, -0.44), Vector2(0.48, 0.28), Kit.INK, 0.06)
			_oval(m, Vector2(0, -0.44), Vector2(0.4, 0.2), Kit.WHITE, 0.08)
			# The mouth is flat and the head round: the bars lie farther out, or its edges would hide them.
			_stroke(m, [Vector2(-0.37, -0.44), Vector2(0.37, -0.44)], 0.033, Kit.INK, 0.16)
			for x: float in [-0.17, 0.0, 0.17]:
				_stroke(m, [Vector2(x, -0.6), Vector2(x, -0.28)], 0.03, Kit.INK, 0.16)
		Face.TURNING:
			# Tongue out of the corner of the mouth.
			_oval(m, Vector2(0.14, -0.47), Vector2(0.16, 0.19), DEEP_PINK, 0.06)
			_oval(m, Vector2(0.14, -0.47), Vector2(0.12, 0.15), PINK, 0.08)
			_stroke(m, [Vector2(-0.22, -0.32), Vector2(-0.05, -0.37), Vector2(0.3, -0.31)], 0.055, Kit.INK, 0.1)
		Face.DELIGHTED:
			_oval(m, Vector2(0, -0.39), Vector2(0.28, 0.2), Kit.INK, 0.06)
			_oval(m, Vector2(0, -0.47), Vector2(0.16, 0.09), PINK, 0.08)
		Face.OOPS:
			_oval(m, Vector2(0, -0.43), Vector2(0.14, 0.17), Kit.INK, 0.06)
			_oval(m, Vector2(0, -0.44), Vector2(0.065, 0.085), DEEP_PINK, 0.08)
		Face.CHEERING:
			_oval(m, Vector2(0, -0.42), Vector2(0.4, 0.27), Kit.INK, 0.06)
			_oval(m, Vector2(0, -0.27), Vector2(0.27, 0.06), Kit.WHITE, 0.08)
			_oval(m, Vector2(0, -0.55), Vector2(0.24, 0.11), PINK, 0.08)
