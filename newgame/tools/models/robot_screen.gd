## The robot's face (robot.gd): a dark screen with round corners in a slim frame, sunk a little behind it, with glowing
## eyes and a smile on it in one of three looks. Each eye belongs to its own part, so it swells out of its puzzle piece.
## All of it is marked as the face, so that a prize keeps it.
extends RefCounted

const Mesher := preload("res://tools/models/kit/block_mesher.gd")

## Calm: tall oval eyes and a thin smile. Delighted: happy arched eyes, an open smile and pink cheeks. Curious: big round
## eyes looking a little up, a small open smile and cheeks.
enum Face {CALM, DELIGHTED, CURIOUS}
## The look the robot wears.
const SHOWN := Face.DELIGHTED

const GLASS := Color("#141B34")
const SHINE := Color("#3A4668")
const FRAME := Color("#D9DEEA")
const LIGHT := Color("#93E9FF")
const PINK := Color("#FF7FB5")
const PUPIL := Color("#1D4E86")

## The screen's middle on the model (the head's middle), and half its width and height, the frame's outside and inside.
const MIDDLE := Vector2(-1.1, 49.7)
const OUTSIDE := Vector2(13.0, 8.2)
const INSIDE := Vector2(11.8, 7.1)
const CORNERS := Vector2(4.4, 3.4)
## The layers from back to front, each at least 0.3 before the one behind: the frame's foot on the head's rounded edge,
## the glass, what is painted flat on it, the eyes, their pupils, and the highlights level with the frame.
const FOOT_Z := 6.4
const GLASS_Z := 8.5
const PAINT_Z := 8.85
const EYE_Z := 9.2
const PUPIL_Z := 9.55
const TOP_Z := 9.9
## Each eye's middle from the screen's, to the side and up; the smile's height and each cheek's place.
const EYE_AT := Vector2(6.0, 2.7)
const SMILE_Y := -2.0
const CHEEK_AT := Vector2(9.2, -2.3)
## One square of a cheek's pixels, and the step from one to the next.
const PIXEL := 0.95
const PIXEL_STEP := 1.1


## parts: the head's part number, the left eye's and the right eye's.
static func lay(m: Mesher, parts: Vector3i, look: Face) -> void:
	var was := m.part
	m.face = true
	m.part = parts.x
	_glass(m)
	m.glow = 1.0
	_mouth(m, look)
	if look != Face.CALM:
		for side: float in [-1.0, 1.0]:
			_cheek(m, MIDDLE + Vector2(CHEEK_AT.x * side, CHEEK_AT.y))
	for side: int in 2:
		m.part = parts.y if side == 0 else parts.z
		_eye(m, MIDDLE + Vector2(EYE_AT.x * (side * 2 - 1), EYE_AT.y), look)
	m.glow = 0.0
	m.face = false
	m.part = was


## A rectangle with round corners, counterclockwise.
static func rounded(middle: Vector2, half: Vector2, radius: float) -> PackedVector2Array:
	var steps := 2 if Mesher.tiny else (3 if Mesher.small else 4)
	var out := PackedVector2Array()
	for corner: int in 4:
		var way := Vector2(1.0 if corner == 0 or corner == 3 else -1.0, 1.0 if corner < 2 else -1.0)
		var centre := middle + (half - Vector2(radius, radius)) * way
		for i in steps + 1:
			out.append(centre + Vector2.from_angle(PI / 2.0 * (corner + float(i) / steps)) * radius)
	return out


static func _at(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


## The frame's ring with its walls, the glass sunk in it and two soft shine stripes.
static func _glass(m: Mesher) -> void:
	var outer := rounded(MIDDLE, OUTSIDE, CORNERS.x)
	var inner := rounded(MIDDLE, INSIDE, CORNERS.y)
	for i in outer.size():
		var j := (i + 1) % outer.size()
		var heart := _at(MIDDLE, 0.0)
		m.quad([_at(outer[i], TOP_Z), _at(outer[j], TOP_Z), _at(inner[j], TOP_Z), _at(inner[i], TOP_Z)], heart, FRAME)
		m.quad([_at(outer[i], FOOT_Z), _at(outer[j], FOOT_Z), _at(outer[j], TOP_Z), _at(outer[i], TOP_Z)],
			_at(MIDDLE, (FOOT_Z + TOP_Z) / 2.0), FRAME.darkened(0.12))
		m.quad([_at(inner[i], GLASS_Z), _at(inner[j], GLASS_Z), _at(inner[j], TOP_Z), _at(inner[i], TOP_Z)],
			_at((outer[i] + outer[j]) / 2.0, (GLASS_Z + TOP_Z) / 2.0), FRAME.darkened(0.3))
	m.prism(inner, Vector3(FOOT_Z, GLASS_Z, 0.0), GLASS)
	for stripe: Vector3 in [Vector3(-11.0, 1.4, 1.3), Vector3(-9.6, -0.2, 0.6)]:
		var from := MIDDLE + Vector2(stripe.x, stripe.y)
		m.bar(from, from + Vector2(1.7, 4.0 * stripe.z / 1.3), stripe.z, Vector3(GLASS_Z - 0.2, PAINT_Z, 0.0), SHINE)


static func _oval(middle: Vector2, radii: Vector2) -> PackedVector2Array:
	var corners := 8 if Mesher.tiny else 16
	var out := PackedVector2Array()
	for i in corners:
		out.append(middle + Vector2.from_angle(TAU * i / corners) * radii)
	return out


static func _shape(m: Mesher, outline: PackedVector2Array, z: float, color: Color) -> void:
	m.prism(outline, Vector3(GLASS_Z - 0.2, z, 0.0), color)


## A curved stroke with round ends: size is (half its width, how far its middle stands over its ends, thickness).
static func _stroke(m: Mesher, middle: Vector2, size: Vector3, color: Color) -> void:
	var steps := 6 if Mesher.small else 10
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	for i in steps + 1:
		var t := lerpf(-1.0, 1.0, float(i) / steps)
		var on := middle + Vector2(t * size.x, (1.0 - t * t) * size.y)
		var across := Vector2(2.0 * t * size.y, size.x).normalized() * size.z / 2.0
		upper.append(on + across)
		lower.append(on - across)
	var line := upper.duplicate()
	_round_end(line, upper[steps], lower[steps])
	lower.reverse()
	line.append_array(lower)
	_round_end(line, lower[steps], upper[0])
	_shape(m, line, EYE_Z if color == LIGHT and middle.y > MIDDLE.y else PAINT_Z, color)


## The half circle from "from" to "to", clockwise, without its two ends.
static func _round_end(line: PackedVector2Array, from: Vector2, to: Vector2) -> void:
	var centre := (from + to) / 2.0
	for i in range(1, 4):
		line.append(centre + (from - centre).rotated(-PI * i / 4.0))


## An open smile: a gently curved upper lip and a round bottom; size is (half its width, its depth).
static func _open_smile(m: Mesher, top: Vector2, size: Vector2) -> void:
	var steps := 7 if Mesher.small else 12
	var line := PackedVector2Array()
	for i in steps + 1:
		var angle := PI + PI * i / steps
		line.append(top + Vector2(cos(angle) * size.x, sin(angle) * size.y))
	for i in range(1, steps):
		var t := lerpf(1.0, -1.0, float(i) / steps)
		line.append(top + Vector2(t * size.x, -(1.0 - t * t) * 0.8))
	_shape(m, line, PAINT_Z, LIGHT)


static func _mouth(m: Mesher, look: Face) -> void:
	var top := MIDDLE + Vector2(0.0, SMILE_Y)
	match look:
		Face.CALM:
			_stroke(m, top + Vector2(0, -0.6), Vector3(4.4, -1.8, 1.2), LIGHT)
		Face.DELIGHTED:
			_open_smile(m, top, Vector2(5.0, 4.2))
			_shape(m, _oval(top + Vector2(0, -2.8), Vector2(2.5, 1.0)), EYE_Z, PINK)
		Face.CURIOUS:
			_open_smile(m, top + Vector2(0, -0.4), Vector2(3.2, 3.2))


static func _eye(m: Mesher, at: Vector2, look: Face) -> void:
	match look:
		Face.CALM:
			_shape(m, _oval(at, Vector2(2.3, 3.5)), EYE_Z, LIGHT)
			_shape(m, _oval(at + Vector2(0.7, 1.5), Vector2(0.8, 0.9)), TOP_Z, Color.WHITE)
		Face.DELIGHTED:
			_stroke(m, at + Vector2(0, -1.4), Vector3(2.9, 2.8, 1.9), LIGHT)
		Face.CURIOUS:
			_shape(m, _oval(at, Vector2(3.3, 3.5)), EYE_Z, LIGHT)
			# The pupil is dark: it lets the light of the eye be, and gives none.
			m.glow = 0.0
			_shape(m, _oval(at + Vector2(0, 0.8), Vector2(1.9, 2.0)), PUPIL_Z, PUPIL)
			m.glow = 1.0
			_shape(m, _oval(at + Vector2(0.7, 1.6), Vector2(0.9, 0.9)), TOP_Z, Color.WHITE)


## A soft blush in square pixels: three across over three across.
static func _cheek(m: Mesher, at: Vector2) -> void:
	for x: int in 3:
		for y: int in 2:
			var middle := at + Vector2(x - 1, y - 0.5) * PIXEL_STEP
			_shape(m, Mesher.ring_points(middle, PIXEL * sqrt(0.5), 4, PI / 4.0), PAINT_Z, PINK)
