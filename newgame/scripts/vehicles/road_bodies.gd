## The bodies of the semi truck, the car and the tractor. `c` is the player's ink.
extends RefCounted

const Pen := preload("res://scripts/vehicles/vehicle_pen.gd")


static func truck(m: Pen, c: Color) -> void:
	m.box(Vector3(0, 0.6, -0.1), Vector3(1.4, 0.3, 3.6), Pen.DARK)
	_truck_front(m, c)
	# Open cab.
	m.block(Vector3(0, 0, -0.2), Vector2(2.1, 1.45), Vector2(0.75, 1.5), Vector2(0.22, 0.1), c)
	# Two tall exhaust pipes ahead of the driver, well to the sides.
	for x: float in [-1.06, 1.06]:
		m.rod(Vector3(x, 0.8, -0.95), Vector3(x, 2.35, -0.95), Vector2(0.11, 0.11), Pen.METAL)
		m.rod(Vector3(x, 2.35, -0.95), Vector3(x, 2.5, -0.95), Vector2(0.14, 0.14), Pen.DARK)
	_trailer(m, c)


# Long nose with a tall grille and a wide bumper.
static func _truck_front(m: Pen, c: Color) -> void:
	m.block(Vector3(0, 0, -1.4), Vector2(1.5, 1.05), Vector2(0.65, 1.65), Vector2(0.3, 0.16), c)
	m.box(Vector3(0, 1.1, -1.93), Vector3(0.95, 0.78, 0.08), Pen.METAL)
	for y: float in [0.98, 1.25]:
		m.box(Vector3(0, y, -1.975), Vector3(0.75, 0.08, 0.03), Pen.DARK)
	m.box(Vector3(0, 0.62, -1.9), Vector3(2.2, 0.28, 0.2), Pen.METAL)
	for x: float in [-0.62, 0.62]:
		m.box(Vector3(x, 1.28, -1.96), Vector3(0.22, 0.24, 0.08), Pen.CREAM)


# The trailer: a low box in the player's color with a cream roof, clear of the driver's head behind them.
static func _trailer(m: Pen, c: Color) -> void:
	m.box(Vector3(0, 0.79, 1.5), Vector3(2.34, 0.22, 0.94), Pen.DARK)
	m.box(Vector3(0, 1.08, 1.53), Vector3(2.34, 0.42, 0.9), c)
	m.box(Vector3(0, 1.34, 1.53), Vector3(2.38, 0.1, 0.94), Pen.CREAM)
	for x: float in [-1.175, 1.175]:
		m.box(Vector3(x, 1.08, 1.53), Vector3(0.03, 0.18, 0.76), Pen.CREAM)
	m.box(Vector3(0, 1.08, 1.98), Vector3(0.07, 0.42, 0.03), Pen.DARK)


# An old round toy car: humped hood, round mudguards, open top, trunk, and a spare wheel standing on the trunk.
static func car(m: Pen, c: Color) -> void:
	var deep := c.darkened(0.3)
	m.block(Vector3(0, 0, 0.05), Vector2(1.76, 3.8), Vector2(0.45, 1.12), Vector2(0.4, 0.2), deep)
	m.block(Vector3(0, 0, -1.25), Vector2(1.16, 1.34), Vector2(1.05, 1.42), Vector2(0.45, 0.22), c)
	m.taper(Vector4(0.86, 0.75, 1.05, 1.42), Vector4(1.9, 0.68, 1.05, 1.36), c)
	for z: float in [-1.25, 1.25]:
		for x: float in [-0.96, 0.96]:
			m.guard(Vector3(x, 0.55, z), Vector2(0.66, 0.46), Vector2(-66.0, 66.0), c)
	_car_trim(m)
	_spare(m)


static func _car_trim(m: Pen) -> void:
	# Low windshield frame, ahead of the driver's chin.
	for x: float in [-0.76, 0.76]:
		m.box(Vector3(x, 1.36, -0.9), Vector3(0.1, 0.5, 0.1), Pen.METAL)
	m.box(Vector3(0, 1.58, -0.9), Vector3(1.64, 0.11, 0.11), Pen.METAL)
	for x: float in [-0.62, 0.62]:
		m.ball(Vector3(x, 1.12, -1.84), Vector3(0.25, 0.25, 0.16), Pen.CREAM, Vector2i(6, 3))
	m.box(Vector3(0, 0.95, -1.89), Vector3(0.6, 0.42, 0.09), Pen.METAL)
	for z: float in [-1.9, 1.9]:
		m.box(Vector3(0, 0.56, z), Vector3(1.9, 0.18, 0.18), Pen.METAL)


# On the back, beside the wind-up key and under the driver's head.
static func _spare(m: Pen) -> void:
	var back := Basis(Vector3.RIGHT, PI / 2.0)
	var tire := m.triangles()
	m.cylinder(Vector3(-0.56, 1.02, 1.87), Vector3(0.42, 0.42, 0.22), Pen.DARK, 10, back)
	m.drop_end(tire, Vector3.FORWARD)
	m.face(Vector3(-0.56, 1.02, 2.0), 0.2, Pen.CREAM, 1.0)


# A narrow high hood, a smoke pipe, and big back wheels that stand out, with a fender lip before each, as a whole
# arch over them would be inside the driver's head.
static func tractor(m: Pen, c: Color) -> void:
	m.box(Vector3(0, 0.68, -0.4), Vector3(0.74, 0.4, 2.9), Pen.DARK)
	m.box(Vector3(0, 0.41, -1.5), Vector3(1.4, 0.14, 0.16), Pen.METAL)
	m.box(Vector3(0, 0.55, -1.5), Vector3(0.2, 0.3, 0.2), Pen.METAL)
	m.box(Vector3(0, 0.9, 0.98), Vector3(1.6, 0.18, 0.18), Pen.METAL)
	_tractor_front(m, c)
	m.block(Vector3(0, 0, 0.35), Vector2(1.24, 1.6), Vector2(0.72, 1.22), Vector2(0.2, 0.1), c)
	for x: float in [-0.72, 0.72]:
		m.guard(Vector3(x, 0.96, 0.98), Vector2(1.04, 0.42), Vector2(-92.0, -60.0), c, 2)
		m.box(Vector3(x * 0.8, 1.0, 0.1), Vector3(0.34, 0.14, 0.14), c.darkened(0.3))
	m.box(Vector3(0, 0.92, 1.52), Vector3(0.34, 0.24, 0.96), Pen.DARK)


static func _tractor_front(m: Pen, c: Color) -> void:
	m.block(Vector3(0, 0, -1.25), Vector2(0.98, 1.4), Vector2(0.75, 1.62), Vector2(0.24, 0.14), c)
	m.box(Vector3(0, 1.22, -1.95), Vector3(0.66, 0.72, 0.07), Pen.METAL)
	for y: float in [1.06, 1.34]:
		m.box(Vector3(0, y, -1.985), Vector3(0.52, 0.08, 0.03), Pen.DARK)
	for x: float in [-0.34, 0.34]:
		m.ball(Vector3(x, 1.6, -1.8), Vector3(0.15, 0.15, 0.13), Pen.CREAM, Vector2i(6, 3))
	# The upright smoke pipe.
	m.rod(Vector3(0.28, 1.6, -1.55), Vector3(0.28, 2.38, -1.55), Vector2(0.12, 0.12), Pen.DARK)
	m.rod(Vector3(0.28, 2.38, -1.55), Vector3(0.28, 2.56, -1.55), Vector2(0.17, 0.17), Pen.METAL)
