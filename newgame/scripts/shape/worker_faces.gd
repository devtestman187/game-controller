## The faces of the toy that carries the pieces, on a head of radius 1 (worker_meshes puts it there). A face is one
## mesh, made once for every toy and swapped for another; no face is sad. The animal heads wear the same faces at
## their own places (toys/faces.gd).
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Pen := preload("res://scripts/toys/face_pen.gd")

enum Face { CALM, CURIOUS, FOCUSED, STRAINING, TURNING, DELIGHTED, OOPS, CHEERING, BLINK }

const PINK := Color("#f28b8b")
## Cheeks when it is hard work, or a surprise.
const FLUSH := Color("#ee5a5a")
const DEEP_PINK := Color("#a8324a")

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
		var pen := Pen.new()
		eyes(pen, face)
		mouth(pen, face)
		cheeks(pen, face)
		_built[face] = pen.mesh(material())
	return _built[face]


## The calm face of a toy whose player is away: no pink, nothing but gray and ink.
static func away_mesh() -> ArrayMesh:
	if _away == null:
		var pen := Pen.new()
		eyes(pen, Face.CALM)
		mouth(pen, Face.CALM)
		_away = pen.mesh(material())
	return _away


static func material() -> StandardMaterial3D:
	if _paint == null:
		_paint = Kit.new().material
	return _paint


static func _two(first: int) -> void:
	for face in range(first, mini(first + 2, Face.size())):
		mesh(face)


static func cheeks(pen: Pen, face: int) -> void:
	var color := PINK
	var size := Vector2(0.14, 0.09)
	if face == Face.STRAINING:
		color = FLUSH
		size = Vector2(0.24, 0.15)
	elif face == Face.OOPS:
		color = FLUSH
		size = Vector2(0.2, 0.12)
	for s: float in [-1.0, 1.0]:
		pen.cheek(s)
		pen.oval(Vector2(s * 0.6, -0.2), size, color, 0.04)


static func eyes(pen: Pen, face: int) -> void:
	for s: float in [-1.0, 1.0]:
		var e := Vector2(s * 0.34, 0.1)
		pen.eyes(s)
		match face:
			Face.CALM, Face.FOCUSED:
				pen.oval(e, Vector2(0.14, 0.2 if face == Face.CALM else 0.15), Kit.INK, 0.06)
				pen.oval(e + Vector2(0.04, 0.06), Vector2(0.05, 0.055), Kit.WHITE, 0.09)
				if face == Face.FOCUSED:
					_brow(pen, [Vector2(s * 0.55, 0.43), Vector2(s * 0.17, 0.31)], 0.06)
			Face.CURIOUS:
				pen.wide_eye(e, Vector2(0.2, 0.25), e + Vector2(0.06, 0.02))
				_brow(pen, [Vector2(s * 0.5, 0.45 + s * 0.04), Vector2(s * 0.34, 0.54 + s * 0.04),
					Vector2(s * 0.18, 0.47 + s * 0.04)], 0.04)
			Face.STRAINING:
				# > < screwed shut.
				pen.stroke([e + Vector2(s * 0.17, 0.16), e + Vector2(-s * 0.12, 0.0),
					e + Vector2(s * 0.17, -0.13)], 0.072)
				_brow(pen, [Vector2(s * 0.57, 0.44), Vector2(s * 0.16, 0.34)], 0.065)
			Face.TURNING:
				pen.wide_eye(e, Vector2(0.18, 0.22), e + Vector2(0.05, 0.07))
				_brow(pen, [Vector2(s * 0.48, 0.45), Vector2(s * 0.2, 0.45 + s * 0.04)], 0.04)
			Face.DELIGHTED:
				pen.stroke([e + Vector2(-0.17, -0.07), e + Vector2(-0.08, 0.08), e + Vector2(0, 0.11),
					e + Vector2(0.08, 0.08), e + Vector2(0.17, -0.07)], 0.07)
			Face.OOPS:
				pen.wide_eye(e, Vector2(0.21, 0.25), e)
				_brow(pen, [Vector2(s * 0.48, 0.52), Vector2(s * 0.22, 0.58)], 0.035)
			Face.CHEERING:
				pen.oval(e, Vector2(0.19, 0.23), Kit.INK, 0.06)
				pen.oval(e + Vector2(0.06, 0.08), Vector2(0.075, 0.085), Kit.WHITE, 0.09)
				pen.oval(e + Vector2(-0.06, -0.08), Vector2(0.045, 0.05), Kit.WHITE, 0.09)
				_brow(pen, [Vector2(s * 0.5, 0.48), Vector2(s * 0.34, 0.55), Vector2(s * 0.2, 0.49)], 0.04)
			Face.BLINK:
				pen.stroke([e + Vector2(-0.14, 0), e + Vector2(0.14, 0)], 0.055)


static func _brow(pen: Pen, points: PackedVector2Array, thick: float) -> void:
	if pen.brows:
		pen.stroke(points, thick)


static func mouth(pen: Pen, face: int) -> void:
	pen.mouth()
	match face:
		Face.CALM, Face.BLINK:
			pen.stroke([Vector2(-0.2, -0.3), Vector2(-0.1, -0.39), Vector2(0, -0.42), Vector2(0.1, -0.39),
				Vector2(0.2, -0.3)], 0.05)
		Face.CURIOUS:
			pen.oval(Vector2(0.03, -0.37), Vector2(0.11, 0.09), Kit.INK, 0.06)
		Face.FOCUSED:
			pen.stroke([Vector2(-0.15, -0.37), Vector2(0.15, -0.35)], 0.055)
		Face.STRAINING:
			_teeth(pen)
		Face.TURNING:
			# Tongue out of the corner of the mouth.
			pen.oval(Vector2(0.14, -0.47), Vector2(0.16, 0.19), DEEP_PINK, 0.06)
			pen.oval(Vector2(0.14, -0.47), Vector2(0.12, 0.15), PINK, 0.08)
			pen.stroke([Vector2(-0.22, -0.32), Vector2(-0.05, -0.37), Vector2(0.3, -0.31)], 0.055, Kit.INK, 0.1)
		Face.DELIGHTED:
			pen.oval(Vector2(0, -0.39), Vector2(0.28, 0.2), Kit.INK, 0.06)
			pen.oval(Vector2(0, -0.47), Vector2(0.16, 0.09), PINK, 0.08)
		Face.OOPS:
			pen.oval(Vector2(0, -0.43), Vector2(0.14, 0.17), Kit.INK, 0.06)
			pen.oval(Vector2(0, -0.44), Vector2(0.065, 0.085), DEEP_PINK, 0.08)
		Face.CHEERING:
			pen.oval(Vector2(0, -0.42), Vector2(0.4, 0.27), Kit.INK, 0.06)
			pen.oval(Vector2(0, -0.27), Vector2(0.27, 0.06), Kit.WHITE, 0.08)
			pen.oval(Vector2(0, -0.55), Vector2(0.24, 0.11), PINK, 0.08)
	pen.end_mouth()


## Gritted teeth: a wide white box with a dark rim and bars.
static func _teeth(pen: Pen) -> void:
	pen.oval(Vector2(0, -0.44), Vector2(0.48, 0.28), Kit.INK, 0.06)
	pen.oval(Vector2(0, -0.44), Vector2(0.4, 0.2), Kit.WHITE, 0.08)
	# The mouth is flat and the head round: the bars lie farther out, or its edges would hide them.
	pen.stroke([Vector2(-0.37, -0.44), Vector2(0.37, -0.44)], 0.033, Kit.INK, 0.16)
	for x: float in [-0.17, 0.0, 0.17]:
		pen.stroke([Vector2(x, -0.6), Vector2(x, -0.28)], 0.03, Kit.INK, 0.16)
