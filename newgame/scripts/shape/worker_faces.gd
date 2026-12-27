## The faces of a moment, drawn with a FacePen where a head of radius 1 has its eyes and mouth: each animal's head
## wears them at its own places (toys/faces.gd). No face is sad.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Pen := preload("res://scripts/toys/face_pen.gd")

enum Face { CALM, CURIOUS, FOCUSED, STRAINING, TURNING, DELIGHTED, OOPS, CHEERING, BLINK }

const PINK := Color("#f28b8b")
## Cheeks when it is hard work, or a surprise.
const FLUSH := Color("#ee5a5a")
const DEEP_PINK := Color("#a8324a")
## The two laughing mouths, in head radii on the plain head: half as wide, the middle of the top edge, how deep below
## it, and how much higher the corners are.
const DELIGHTED_LAUGH := Vector4(0.32, -0.29, 0.28, 0.055)
const CHEERING_LAUGH := Vector4(0.43, -0.27, 0.34, 0.075)
## Corner to corner in this many columns: few, as the title's triangles are counted.
const LAUGH_STEPS := 6
## Teeth and tongue reach this share of the half width. The dark lip over the teeth and the one under the tongue, in
## head radii: a layer in front lies a little lower on the face than the one behind, so both look alike.
const INSIDE := 0.74
const TOP_LIP := 0.018
const LOW_LIP := 0.028
## How much of the mouth's depth the teeth and the tongue take.
const TEETH_SHARE := 0.2
const TONGUE_SHARE := 0.6

static var _paint: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _paint == null:
		_paint = Kit.new().material
	return _paint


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
			_laugh(pen, DELIGHTED_LAUGH)
		Face.OOPS:
			pen.oval(Vector2(0, -0.43), Vector2(0.14, 0.17), Kit.INK, 0.06)
			pen.oval(Vector2(0, -0.44), Vector2(0.065, 0.085), DEEP_PINK, 0.08)
		Face.CHEERING:
			_laugh(pen, CHEERING_LAUGH)
	pen.end_mouth()


## An open, laughing mouth: a nearly flat top with its corners up, a round bottom, teeth along the top and the tongue
## at the bottom. The dark shows all round them, so that the outline reads as a smile even when it is small.
static func _laugh(pen: Pen, laugh: Vector4) -> void:
	var half := laugh.x * (pen.head.laugh_wide if pen.head != null else 1.0)
	var deep := laugh.z
	var lowest := laugh.y - deep
	var ink: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
	var teeth: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
	var tongue: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
	for i in LAUGH_STEPS + 1:
		# Closer together toward the corners, where the bottom turns up.
		var u := -cos(PI * i / LAUGH_STEPS)
		var top := laugh.y + laugh.w * u * u
		ink[0].append(Vector2(u * half, top))
		ink[1].append(Vector2(u * half, top - deep * sqrt(maxf(0.0, 1.0 - u * u))))
		var inner := u * INSIDE
		var inner_top := laugh.y + laugh.w * inner * inner
		var inner_low := inner_top - deep * sqrt(1.0 - inner * inner) + LOW_LIP
		teeth[0].append(Vector2(inner * half, inner_top - TOP_LIP))
		teeth[1].append(Vector2(inner * half, inner_top - TOP_LIP - deep * TEETH_SHARE))
		var heap := lowest + deep * TONGUE_SHARE * (1.0 - 0.25 * u * u)
		tongue[0].append(Vector2(inner * half, maxf(inner_low, heap)))
		tongue[1].append(Vector2(inner * half, inner_low))
	pen.band(ink[0], ink[1], 2, Kit.INK, 0.05)
	pen.band(teeth[0], teeth[1], 1, Kit.WHITE, 0.062)
	pen.band(tongue[0], tongue[1], 1, PINK, 0.062)


## Gritted teeth: a wide white box with a dark rim and bars.
static func _teeth(pen: Pen) -> void:
	pen.oval(Vector2(0, -0.44), Vector2(0.48, 0.28), Kit.INK, 0.06)
	pen.oval(Vector2(0, -0.44), Vector2(0.4, 0.2), Kit.WHITE, 0.08)
	# The mouth is flat and the head round: the bars lie farther out, or its edges would hide them.
	pen.stroke([Vector2(-0.37, -0.44), Vector2(0.37, -0.44)], 0.033, Kit.INK, 0.16)
	for x: float in [-0.17, 0.0, 0.17]:
		pen.stroke([Vector2(x, -0.6), Vector2(x, -0.28)], 0.03, Kit.INK, 0.16)
