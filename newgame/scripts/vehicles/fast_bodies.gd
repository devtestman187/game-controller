## The bodies of the F1 car, the electric car and the motorcycle. `c` is the player's ink.
extends RefCounted

const Pen := preload("res://scripts/vehicles/vehicle_pen.gd")


# A smooth bubble with no grille and no pipes: its signs are yellow bolts on dark grounds, on top, in front and on
# both sides, and a plug on a cord for a tail.
static func electric(m: Pen, c: Color) -> void:
	m.block(Vector3.ZERO, Vector2(2.08, 3.92), Vector2(0.34, 1.02), Vector2(0.85, 0.3), c)
	m.block(Vector3(0, 0, -1.02), Vector2(1.76, 1.72), Vector2(0.9, 1.4), Vector2(0.7, 0.34), c)
	m.ball(Vector3(0, 0.98, 1.15), Vector3(0.92, 0.5, 0.8), c, Vector2i(10, 4), PI * 0.5)
	_bolts(m)
	# The cord lies over the tail to one side and ends in a plug with two prongs, under the driver's head.
	m.rod(Vector3(-0.3, 1.38, 1.5), Vector3(-0.85, 1.3, 1.6), Vector2(0.13, 0.13), Pen.DARK)
	m.box(Vector3(-0.89, 1.22, 1.6), Vector3(0.69, 0.54, 0.61), Pen.CREAM)
	for x: float in [-1.06, -0.72]:
		m.box(Vector3(x, 1.22, 1.944), Vector3(0.14, 0.31, 0.11), Pen.METAL)


static func _bolts(m: Pen) -> void:
	# On the nose's top, flat toward the sky.
	m.rod(Vector3(0, 1.38, -1.08), Vector3(0, 1.45, -1.08), Vector2(0.74, 0.74), Pen.DARK, 12)
	m.bolt(Vector3(0, 1.49, -1.08), Basis.IDENTITY, 0.94)
	# On the nose's face, for the low look from ahead.
	m.box(Vector3(0, 1.08, -1.9), Vector3(0.62, 0.62, 0.05), Pen.DARK)
	m.bolt(Vector3(0, 1.08, -1.93),
		Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)), 0.38)
	m.box(Vector3(0, 0.62, -1.96), Vector3(1.35, 0.15, 0.06), Pen.CREAM)
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(side * 1.045, 0.68, 0.0), Vector3(0.05, 0.74, 1.0), Pen.DARK)
		var turn := Basis(Vector3.BACK, -side * PI / 2.0) * Basis(Vector3.UP, side * PI / 2.0)
		m.bolt(Vector3(side * 1.08, 0.68, 0.0), turn, 0.62)


# A pointed nose, side pods, a wide wing in front and a high one behind.
static func f1(m: Pen, c: Color) -> void:
	m.taper(Vector4(-1.98, 0.17, 0.45, 0.72), Vector4(-0.55, 0.52, 0.4, 1.15), c)
	m.block(Vector3(0, 0, 0.35), Vector2(1.2, 1.8), Vector2(0.38, 1.25), Vector2(0.25, 0.12), c)
	m.taper(Vector4(1.2, 0.46, 0.5, 1.32), Vector4(1.98, 0.22, 0.75, 1.12), c)
	for x: float in [-0.74, 0.74]:
		_pod(m, x, c)
	m.box(Vector3(0, 0.38, -1.78), Vector3(2.3, 0.12, 0.42), Pen.CREAM)
	for x: float in [-1.12, 1.12]:
		m.box(Vector3(x, 0.5, -1.78), Vector3(0.12, 0.36, 0.46), c)
	_rear_wing(m, c)
	# Bare axles to the open wheels.
	for z: float in [-1.15, 1.15]:
		m.box(Vector3(0, 0.55 if z < 0 else 0.62, z), Vector3(1.75, 0.09, 0.14), Pen.METAL)
	m.box(Vector3(0, 0.955, -1.22), Vector3(0.18, 0.05, 1.46), Pen.CREAM, Basis(Vector3.RIGHT, -0.29))


# Behind the driver and under their head.
static func _rear_wing(m: Pen, c: Color) -> void:
	for x: float in [-0.5, 0.5]:
		m.box(Vector3(x, 1.2, 1.78), Vector3(0.1, 0.3, 0.18), Pen.DARK)
	m.box(Vector3(0, 1.36, 1.8), Vector3(2.16, 0.14, 0.38), c)
	m.box(Vector3(0, 1.45, 1.93), Vector3(2.16, 0.08, 0.12), Pen.CREAM)
	for x: float in [-1.12, 1.12]:
		m.box(Vector3(x, 1.28, 1.75), Vector3(0.12, 0.44, 0.48), c)


static func _pod(m: Pen, x: float, c: Color) -> void:
	m.slab([Vector3(x - 0.24, 0.4, -0.45), Vector3(x + 0.24, 0.4, -0.45),
		Vector3(x + 0.24, 0.4, 0.62), Vector3(x - 0.24, 0.4, 0.62)],
		[Vector3(x - 0.2, 0.9, -0.35), Vector3(x + 0.2, 0.9, -0.35),
		Vector3(x + 0.2, 0.9, 0.62), Vector3(x - 0.2, 0.9, 0.62)], c)


# A fat one on three wheels: long forks, wide handlebars, a round tank and a tail.
static func motorcycle(m: Pen, c: Color) -> void:
	_front_end(m, c)
	m.ball(Vector3(0, 1.08, -0.22), Vector3(0.66, 0.46, 0.78), c, Vector2i(8, 4))
	m.box(Vector3(0, 0.82, 0.0), Vector3(0.34, 0.3, 1.5), Pen.DARK)
	_engine(m, c)
	m.box(Vector3(0, 1.08, 0.66), Vector3(0.86, 0.3, 1.3), Pen.DARK)
	m.taper(Vector4(0.9, 0.56, 0.8, 1.42), Vector4(1.98, 0.3, 1.02, 1.36), c)
	m.box(Vector3(0, 0.52, 1.25), Vector3(1.4, 0.14, 0.14), Pen.METAL)
	m.box(Vector3(0, 0.66, 1.0), Vector3(0.3, 0.16, 0.7), Pen.METAL)


static func _front_end(m: Pen, c: Color) -> void:
	var hub := Vector3(0, 0.853, -1.15)
	for x: float in [-0.45, 0.45]:
		m.rod(Vector3(x, 0.853, -1.15), Vector3(x * 0.8, 1.6, -0.98), Vector2(0.11, 0.11), Pen.METAL)
	m.box(hub, Vector3(1.02, 0.18, 0.18), Pen.METAL)
	m.rod(Vector3(-1.0, 1.6, -1.0), Vector3(1.0, 1.6, -1.0), Vector2(0.1, 0.1), Pen.METAL)
	for x: float in [-1.02, 1.02]:
		m.rod(Vector3(x - 0.17, 1.6, -1.0), Vector3(x + 0.17, 1.6, -1.0), Vector2(0.15, 0.15), Pen.DARK)
	m.ball(Vector3(0, 1.38, -1.32), Vector3(0.32, 0.32, 0.28), c, Vector2i(8, 4))
	m.ball(Vector3(0, 1.38, -1.57), Vector3(0.23, 0.23, 0.08), Pen.CREAM, Vector2i(6, 3))
	# The fender covers the wheel's front and top, ahead of an elephant driver's trunk.
	m.guard(hub, Vector2(0.94, 0.56), Vector2(-65.0, -5.0), c)


# The engine under the tank, with side covers in the player's color and two pipes.
static func _engine(m: Pen, c: Color) -> void:
	m.box(Vector3(0, 0.66, 0.15), Vector3(0.74, 0.5, 0.74), Pen.METAL)
	for x: float in [-0.44, 0.44]:
		m.box(Vector3(x, 0.72, 0.15), Vector3(0.16, 0.5, 1.0), c)
	for x: float in [-0.42, 0.42]:
		m.rod(Vector3(x * 1.3, 0.38, -0.1), Vector3(x * 1.4, 0.58, 1.9), Vector2(0.11, 0.17), Pen.METAL)
