## The eight faces a player can pick, drawn with a FacePen where today's head has its eyes and mouth: the pen moves
## them to the animal's places. Sizes follow the approved picture.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Pen := preload("res://scripts/toys/face_pen.gd")
const Faces := preload("res://scripts/shape/worker_faces.gd")

const LENS := Color("#2f2a4d")
const STAR := Color("#ffd34d")
## The corners of a star, its points' reach and the reach between them.
const STAR_CORNERS := 10
const STAR_REACH := Vector2(0.27, 0.12)
const STAR_RIM := 0.045
## The corners of the round bottom of an open mouth.
const MOUTH_CORNERS := 10
## The open mouth's middle of the top edge, its half width and its depth.
const OPEN_TOP := -0.25
const OPEN_REACH := 0.34


static func eyes(pen: Pen, face: String) -> void:
	for s: float in [-1.0, 1.0]:
		var e := Vector2(s * Pen.PLAIN_EYE.x, Pen.PLAIN_EYE.y)
		pen.eyes(s)
		match face:
			"wink":
				if s < 0.0:
					_dot(pen, e)
				else:
					pen.stroke([e + Vector2(-0.16, -0.01), e + Vector2(-0.08, 0.07), e + Vector2(0, 0.09),
						e + Vector2(0.08, 0.07), e + Vector2(0.16, -0.01)], 0.05)
			"googly":
				_googly(pen, e, s)
			"star":
				_star(pen, e, STAR_REACH + Vector2.ONE * STAR_RIM, Kit.INK, 0.17)
				_star(pen, e, STAR_REACH, STAR, 0.19)
			"cool":
				_lens(pen, e)
			"angel":
				_shining(pen, e, s)
			_:
				_dot(pen, e)
	if face == "cool":
		_bridge(pen)


static func mouth(pen: Pen, face: String) -> void:
	pen.mouth()
	match face:
		"teeth":
			_open(pen)
			pen.shape([Vector2(-0.27, -0.27), Vector2(0.27, -0.27), Vector2(0.25, -0.37), Vector2(-0.25, -0.37)],
				Kit.WHITE, 0.09)
		"googly":
			_open(pen)
			pen.oval(Vector2(0, -0.48), Vector2(0.17, 0.08), Faces.PINK, 0.09)
			pen.shape([Vector2(-0.12, -0.26), Vector2(0.12, -0.26), Vector2(0.12, -0.4), Vector2(-0.12, -0.4)],
				Kit.WHITE, 0.1)
			pen.stroke([Vector2(0, -0.27), Vector2(0, -0.39)], 0.012, Kit.INK, 0.115)
		"tongue":
			_tongue(pen)
		"cool":
			pen.stroke([Vector2(-0.19, -0.39), Vector2(-0.02, -0.41), Vector2(0.19, -0.3)], 0.055)
		"angel":
			pen.stroke([Vector2(-0.14, -0.34), Vector2(-0.07, -0.4), Vector2(0, -0.42), Vector2(0.07, -0.4),
				Vector2(0.14, -0.34)], 0.045)
		_:
			pen.stroke([Vector2(-0.22, -0.3), Vector2(-0.11, -0.39), Vector2(0, -0.42), Vector2(0.11, -0.39),
				Vector2(0.22, -0.3)], 0.055)
	pen.end_mouth()


static func cheeks(pen: Pen, face: String) -> void:
	if face == "cool":
		return
	var size := Vector2(0.18, 0.115) if face == "angel" else Vector2(0.13, 0.085)
	for s: float in [-1.0, 1.0]:
		pen.cheek(s)
		pen.oval(Vector2(s * Pen.PLAIN_CHEEK.x, Pen.PLAIN_CHEEK.y), size, Faces.PINK, 0.04)


static func _dot(pen: Pen, at: Vector2) -> void:
	pen.oval(at, Vector2(0.12, 0.17), Kit.INK, 0.06)
	pen.oval(at + Vector2(0.035, 0.055), Vector2(0.042, 0.048), Kit.WHITE, 0.09)


## One eye larger than the other, the pupils looking two ways.
static func _googly(pen: Pen, at: Vector2, side: float) -> void:
	if side < 0.0:
		pen.wide_eye(at + Vector2(0, 0.01), Vector2.ONE * 0.24, at + Vector2(-0.07, -0.08))
	else:
		pen.wide_eye(at + Vector2(0, 0.02), Vector2.ONE * 0.2, at + Vector2(0.07, 0.09))


static func _star(pen: Pen, at: Vector2, reach: Vector2, color: Color, out: float) -> void:
	var corners := PackedVector2Array()
	for i in STAR_CORNERS:
		var a := TAU * i / STAR_CORNERS
		corners.append(at + Vector2(sin(a), cos(a)) * (reach.x if i % 2 == 0 else reach.y))
	pen.shape(corners, color, out)


## A dark glass with an ink rim and a glint.
static func _lens(pen: Pen, at: Vector2) -> void:
	var glass: PackedVector2Array = [at + Vector2(-0.27, 0.18), at + Vector2(0.27, 0.18),
		at + Vector2(0.21, -0.15), at + Vector2(-0.21, -0.15)]
	# Far enough out that the dog's ears, which lie on the head beside the eyes, stay behind the glasses.
	pen.shape(glass, LENS, 0.19)
	glass.append(glass[0])
	pen.stroke(glass, 0.03, Kit.INK, 0.2)
	pen.stroke([at + Vector2(-0.14, 0.08), at + Vector2(-0.05, 0.08)], 0.027, Kit.WHITE, 0.22)


static func _bridge(pen: Pen) -> void:
	var head := pen.head
	var high := head.eye.y + 0.1 if head != null else Pen.PLAIN_EYE.y + 0.1
	var half := (head.eye.x if head != null else Pen.PLAIN_EYE.x) - 0.24
	pen.own_places(head.eye_front if head != null else 0.0)
	pen.stroke([Vector2(-half, high), Vector2(0, high + 0.03), Vector2(half, high)], 0.035, Kit.INK, 0.21)


## A big ink eye with two glints and two short lashes on its outer side.
static func _shining(pen: Pen, at: Vector2, side: float) -> void:
	pen.oval(at, Vector2(0.17, 0.21), Kit.INK, 0.06)
	pen.oval(at + Vector2(-0.055, 0.08), Vector2(0.065, 0.07), Kit.WHITE, 0.09)
	pen.oval(at + Vector2(0.06, -0.075), Vector2(0.035, 0.038), Kit.WHITE, 0.09)
	for rise: float in [0.07, -0.04]:
		pen.stroke([at + Vector2(side * 0.14, rise), at + Vector2(side * 0.27, rise + 0.05)], 0.026)


## A smile with the tongue hanging from it, longer on a head that asks for it.
static func _tongue(pen: Pen) -> void:
	var long := pen.head.tongue_long if pen.head != null else 1.0
	var wide := pen.head.tongue_wide if pen.head != null else 1.0
	var middle := Vector2(0, -0.4 - 0.1 * long)
	pen.oval(middle, Vector2(0.15 * wide, 0.17 * long), Kit.INK, 0.07)
	pen.oval(middle, Vector2(0.11 * wide, 0.13 * long), Faces.PINK, 0.09)
	pen.stroke([middle + Vector2(0, 0.05) * long, middle - Vector2(0, 0.05) * long], 0.015, Faces.DEEP_PINK, 0.11)
	pen.stroke([Vector2(-0.3, -0.3), Vector2(-0.15, -0.38), Vector2(0, -0.4), Vector2(0.15, -0.38),
		Vector2(0.3, -0.3)], 0.055, Kit.INK, 0.12)


## An open laughing mouth: flat on top, round below.
static func _open(pen: Pen) -> void:
	var rim := PackedVector2Array()
	for i in MOUTH_CORNERS + 1:
		var a := PI + PI * i / MOUTH_CORNERS
		rim.append(Vector2(cos(a), sin(a)) * OPEN_REACH + Vector2(0, OPEN_TOP))
	pen.shape(rim, Kit.INK, 0.06)
	rim.append(rim[0])
	pen.stroke(rim, 0.03, Kit.INK, 0.07)
