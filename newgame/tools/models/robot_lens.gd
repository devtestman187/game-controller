## The robot's eyes (robot.gd): a toy camera's lens, a stepped barrel that stands out of the head and looks a little to
## the middle. From the head outward: a silver flange with notches, a dark step, the piece's thin yellow ring, the
## aperture's blades and deep glass with a violet shine. All of it is marked as the face, so that a prize keeps it.
extends RefCounted

const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")

## The metals are neutral, so that only the glass is blue.
const METAL := Color("#D3D7DE")
const STEEL := Color("#454956")
const NOTCH := Color("#2B2F38")
const BLADE := Color("#8A8E99")
const BLADE_DARK := Color("#5F626D")
const GLASS := Color("#2B2C86")
const SHINE := Color("#7560E0")

## Each lens's radius in model units and how much further out it stands than the head's face, at this z. The two differ
## a little, as a toy camera's do; side 0 is the left.
const RADII: Array[float] = [6.3, 6.8]
const OUT: Array[float] = [0.0, 0.9]
const HEAD_FRONT := 8.0
## Each lens turns this far toward the middle.
const TURN_RAD := 0.16
const NOTCHES := 14
const BLADES := 6


## Lays one lens with its middle over this point of the head's face.
static func lay(m: Mesher, at: Vector2, side: int) -> void:
	var was := m.place
	var turn := TURN_RAD if side == 0 else -TURN_RAD
	m.place = was * Transform3D(Basis(Vector3.UP, turn), Vector3(at.x, at.y, HEAD_FRONT + OUT[side]))
	m.face = true
	var r := RADII[side]
	_disc(m, r, Vector2(-1.0 - OUT[side], 1.6), METAL)
	for i in NOTCHES:
		var way := Vector2.from_angle(TAU * (i + 0.5) / NOTCHES)
		m.bar(way * r * 0.82, way * r * 0.99, r * 0.11, Vector3(1.2, 2.1, 0.15), NOTCH)
	_disc(m, r * 0.81, Vector2(1.0, 3.8), STEEL)
	_disc(m, r * 0.74, Vector2(3.0, 4.4), METAL)
	m.glow = 0.5
	_disc(m, r * 0.68, Vector2(3.6, 5.2), Palette.YELLOW)
	m.glow = 0.0
	_aperture(m, r * 0.57)
	m.face = false
	m.place = was


static func _disc(m: Mesher, radius: float, deep: Vector2, color: Color) -> void:
	m.prism(Mesher.ring_points(Vector2.ZERO, radius, 16), Vector3(deep.x, deep.y, 0.5), color)


## Blades that overlap in a swirl round a six-cornered opening, the glass in it, a shine low and one highlight high.
static func _aperture(m: Mesher, r: float) -> void:
	_disc(m, r, Vector2(4.6, 5.5), BLADE_DARK)
	var open := Mesher.ring_points(Vector2.ZERO, r * 0.76, BLADES)
	var rim := Mesher.ring_points(Vector2.ZERO, r * 0.99, BLADES, TAU / BLADES * 1.4)
	for i in BLADES:
		var next := (i + 1) % BLADES
		m.prism([open[i], rim[posmod(i - 1, BLADES)], rim[i], open[next]], Vector3(5.2, 6.0, 0.0),
			BLADE if i % 2 == 0 else BLADE_DARK)
	m.prism(open, Vector3(5.4, 6.3, 0.0), GLASS)
	var shine := PackedVector2Array()
	for i in 5:
		shine.append(Vector2.from_angle(PI * (1.0 + i * 0.125)) * r * 0.62)
	for i in 3:
		shine.append(Vector2.from_angle(PI * (1.43 - i * 0.2)) * r * 0.22)
	m.glow = 0.4
	m.prism(shine, Vector3(6.0, 6.6, 0.0), SHINE)
	m.glow = 0.0
	m.prism(Mesher.ring_points(Vector2(0.24, 0.26) * r, r * 0.19, 8), Vector3(6.2, 7.0, 0.2), Color.WHITE)
	m.prism(Mesher.ring_points(Vector2(-0.05, -0.34) * r, r * 0.07, 6), Vector3(6.4, 6.9, 0.0), Color.WHITE)
