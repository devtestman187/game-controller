## The bodies of the outboard boat and the jet car. `c` is the player's ink.
extends RefCounted

const Pen := preload("res://scripts/vehicles/vehicle_pen.gd")

## The height of the jet's middle line, and of its nozzle's, lower so that both stay under the driver's head.
const JET_Y := 0.84
const NOZZLE_Y := 0.78


# A hull on a little trailer, with an outboard motor hung off its stern.
static func boat(m: Pen, c: Color) -> void:
	_hull(m, c)
	_motor(m)
	for x: float in [-0.5, 0.5]:
		m.box(Vector3(x, 0.48, 0.2), Vector3(0.14, 0.14, 2.5), Pen.METAL)
	for z: float in [-0.35, 1.0]:
		m.box(Vector3(0, 0.43, z), Vector3(1.8, 0.1, 0.1), Pen.METAL)
	m.box(Vector3(0, 0.48, -1.45), Vector3(0.14, 0.14, 0.9), Pen.METAL)
	m.ball(Vector3(0, 0.48, -1.88), Vector3(0.13, 0.13, 0.12), Pen.DARK, Vector2i(6, 3))


# A pointed bow, a flat stern, narrower below, with a cream rail and a fore deck.
static func _hull(m: Pen, c: Color) -> void:
	var plan: Array[Vector2] = [Vector2(0, -2.0), Vector2(0.72, -1.38), Vector2(1.1, -0.45), Vector2(1.06, 1.6),
		Vector2(-1.06, 1.6), Vector2(-1.1, -0.45), Vector2(-0.72, -1.38)]
	var keel := PackedVector3Array()
	var waist := PackedVector3Array()
	var rim := PackedVector3Array()
	var rim_high := PackedVector3Array()
	for p in plan:
		keel.append(Vector3(p.x * 0.55, 0.52, p.y * 0.78 + 0.22))
		waist.append(Vector3(p.x * 0.98, 1.08, p.y))
		rim.append(Vector3(p.x, 1.08, p.y))
		rim_high.append(Vector3(p.x, 1.27, p.y))
	m.slab(keel, waist, c, true)
	m.slab(rim, rim_high, Pen.CREAM)
	var fore: Array[Vector2] = [Vector2(0, -1.72), Vector2(0.6, -1.2), Vector2(0.9, -0.55), Vector2(-0.9, -0.55),
		Vector2(-0.6, -1.2)]
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	for p in fore:
		low.append(Vector3(p.x, 1.27, p.y))
		high.append(Vector3(p.x, 1.4, p.y))
	m.slab(low, high, c)
	m.box(Vector3(0, 1.28, 0.55), Vector3(1.7, 0.06, 1.9), c.darkened(0.3))


# Hung low on the stern, under the driver's head.
static func _motor(m: Pen) -> void:
	m.box(Vector3(0, 1.1, 1.66), Vector3(0.5, 0.3, 0.16), Pen.METAL)
	m.block(Vector3(0, 0, 1.78), Vector2(1.16, 0.44), Vector2(0.78, 1.44), Vector2(0.2, 0.16), Pen.METAL)
	m.box(Vector3(0, 1.14, 1.775), Vector3(1.2, 0.2, 0.45), Pen.DARK)
	m.box(Vector3(0, 1.43, 1.78), Vector3(0.5, 0.08, 0.18), Pen.DARK)
	m.box(Vector3(0, 0.62, 1.84), Vector3(0.18, 0.4, 0.22), Pen.METAL)
	m.ball(Vector3(0, 0.42, 1.82), Vector3(0.14, 0.14, 0.16), Pen.METAL, Vector2i(6, 3))
	for a: float in [0.0, TAU / 3.0, -TAU / 3.0]:
		m.box(Vector3(sin(a) * 0.22, 0.42 + cos(a) * 0.22, 1.9), Vector3(0.2, 0.36, 0.06), Pen.CREAM,
			Basis(Vector3.BACK, -a))


# A car with a turbine: a round nose, swept wings in front where the head does not cover them, low tail planes, and a
# big nozzle with a flame.
static func jet(m: Pen, c: Color) -> void:
	var body := m.triangles()
	m.rod(Vector3(0, JET_Y, -0.9), Vector3(0, JET_Y, 1.1), Vector2(0.66, 0.66), c, 8)
	m.drop_end(body, Vector3.FORWARD)
	# A round blunt nose: a sharp one with a pale point read as a pencil.
	var nose := m.triangles()
	m.rod(Vector3(0, JET_Y, -0.9), Vector3(0, JET_Y, -1.68), Vector2(0.66, 0.36), c, 8)
	m.drop_end(nose, Vector3.BACK)
	m.ball(Vector3(0, JET_Y, -1.66), Vector3(0.37, 0.37, 0.33), Pen.METAL, Vector2i(6, 3))
	for side: float in [-1.0, 1.0]:
		_intake(m, side, c)
		_wing(m, side, c)
		_tail_plane(m, side, c)
	_nozzle(m)
	for z: float in [-1.05, 1.15]:
		m.box(Vector3(0, 0.46, z), Vector3(1.8, 0.12, 0.14), Pen.METAL)
	m.box(Vector3(0, 0.55, -1.05), Vector3(0.16, 0.24, 0.16), Pen.METAL)


# The nozzle, the flame out of it, and the post that holds the wind-up key over them.
static func _nozzle(m: Pen) -> void:
	m.box(Vector3(0, 1.47, 1.46), Vector3(0.2, 0.18, 0.16), Pen.METAL)
	m.rod(Vector3(0, NOZZLE_Y, 1.05), Vector3(0, NOZZLE_Y, 1.52), Vector2(0.58, 0.76), Pen.METAL, 10)
	# An orange rim round a yellow core, both giving their own light.
	var rim := m.triangles()
	m.rod(Vector3(0, NOZZLE_Y, 1.53), Vector3(0, NOZZLE_Y, 1.86), Vector2(0.6, 0.0), Color.BLACK, 8)
	m.light_since(rim, 2)
	var core := m.triangles()
	m.rod(Vector3(0, NOZZLE_Y, 1.54), Vector3(0, NOZZLE_Y, 2.0), Vector2(0.38, 0.0), Color.BLACK, 6)
	m.light_since(core, 1)


static func _intake(m: Pen, side: float, c: Color) -> void:
	var x := side * 0.78
	var back := m.triangles()
	m.rod(Vector3(x, JET_Y, -0.35), Vector3(x, JET_Y, 0.75), Vector2(0.34, 0.22), c.darkened(0.3), 8)
	m.drop_end(back, Vector3.FORWARD)
	m.rod(Vector3(x, JET_Y, -0.54), Vector3(x, JET_Y, -0.35), Vector2(0.4, 0.4), Pen.METAL, 8)
	m.face(Vector3(x, JET_Y, -0.57), 0.27, Pen.DARK, -1.0, 6)


# Swept wings well ahead of the driver, so that the head leaves them in sight from above, with a pale front edge and
# pale tips against the player's color of the disc under the car.
static func _wing(m: Pen, side: float, c: Color) -> void:
	m.slab([Vector3(side * 0.4, 1.04, -1.85), Vector3(side * 1.18, 1.04, -1.45),
		Vector3(side * 1.18, 1.04, -0.8), Vector3(side * 0.4, 1.04, -0.75)],
		[Vector3(side * 0.4, 1.24, -1.85), Vector3(side * 1.18, 1.18, -1.45),
		Vector3(side * 1.18, 1.18, -0.8), Vector3(side * 0.4, 1.24, -0.75)], c, true)
	m.rod(Vector3(side * 0.42, 1.18, -1.86), Vector3(side * 1.18, 1.13, -1.47), Vector2(0.1, 0.1), Pen.CREAM, 4)
	m.box(Vector3(side * 1.18, 1.14, -1.14), Vector3(0.12, 0.24, 0.72), Pen.CREAM)


# Low cream planes at the tail with tips in the player's color, far under the head's spikes.
static func _tail_plane(m: Pen, side: float, c: Color) -> void:
	m.slab([Vector3(side * 0.5, 0.96, 0.85), Vector3(side * 0.5, 0.96, 1.5),
		Vector3(side * 0.62, 0.96, 1.5), Vector3(side * 0.62, 0.96, 0.85)],
		[Vector3(side * 1.06, 1.34, 1.4), Vector3(side * 1.06, 1.34, 1.95),
		Vector3(side * 1.2, 1.34, 1.95), Vector3(side * 1.2, 1.34, 1.4)], Pen.CREAM, true)
	m.box(Vector3(side * 1.12, 1.4, 1.68), Vector3(0.22, 0.18, 0.6), c)
