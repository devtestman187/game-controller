## The light bodies of the outboard boat, the tractor, the motorcycle and the jet car. `c` is the player's ink.
extends RefCounted

const Pen := preload("res://scripts/vehicles/vehicle_pen.gd")
const Shapes := preload("res://scripts/vehicles/light_road.gd")
## The flame's heights, as the full jet's.
const Full := preload("res://scripts/vehicles/odd_bodies.gd")


static func boat(m: Pen, c: Color) -> void:
	_hull(m, c)
	# The outboard motor on the stern, and its propeller.
	Shapes.box(m, Vector3(0, 1.11, 1.78), Vector3(1.16, 0.66, 0.44), Pen.METAL)
	Shapes.box(m, Vector3(0, 1.14, 1.775), Vector3(1.2, 0.2, 0.45), Pen.DARK)
	Shapes.box(m, Vector3(0, 0.62, 1.84), Vector3(0.18, 0.4, 0.22), Pen.METAL)
	for a: float in [0.0, TAU / 3.0, -TAU / 3.0]:
		var at := Vector3(sin(a) * 0.22, 0.42 + cos(a) * 0.22, 1.96)
		var along := Vector3(sin(a), cos(a), 0) * 0.18
		var across := Vector3(cos(a), -sin(a), 0) * 0.1
		m.quad([at - along - across, at + along - across, at + along + across, at - along + across], Pen.CREAM,
			Vector3.BACK)
	for x: float in [-0.5, 0.5]:
		Shapes.box(m, Vector3(x, 0.48, 0.2), Vector3(0.14, 0.14, 2.5), Pen.METAL)
	for z: float in [-0.35, 1.0]:
		Shapes.box(m, Vector3(0, 0.43, z), Vector3(1.8, 0.1, 0.1), Pen.METAL)
	Shapes.box(m, Vector3(0, 0.48, -1.53), Vector3(0.14, 0.14, 0.95), Pen.METAL)


static func _hull(m: Pen, c: Color) -> void:
	var plan: Array[Vector2] = [Vector2(0, -2.0), Vector2(0.72, -1.38), Vector2(1.1, -0.45), Vector2(1.06, 1.6),
		Vector2(-1.06, 1.6), Vector2(-1.1, -0.45), Vector2(-0.72, -1.38)]
	var keel := PackedVector3Array()
	var waist := PackedVector3Array()
	for p in plan:
		keel.append(Vector3(p.x * 0.55, 0.52, p.y * 0.78 + 0.22))
		waist.append(Vector3(p.x, 1.08, p.y))
	m.slab(keel, waist, c)
	Shapes.prism(m, plan, Vector2(1.08, 1.27), Pen.CREAM)
	var fore: Array[Vector2] = [Vector2(0, -1.72), Vector2(0.6, -1.2), Vector2(0.9, -0.55), Vector2(-0.9, -0.55),
		Vector2(-0.6, -1.2)]
	Shapes.prism(m, fore, Vector2(1.27, 1.4), c)
	m.quad([Vector3(-0.85, 1.29, -0.4), Vector3(0.85, 1.29, -0.4), Vector3(0.85, 1.29, 1.5),
		Vector3(-0.85, 1.29, 1.5)], c.darkened(0.3))


static func tractor(m: Pen, c: Color) -> void:
	Shapes.box(m, Vector3(0, 0.68, -0.4), Vector3(0.74, 0.4, 2.9), Pen.DARK)
	Shapes.box(m, Vector3(0, 0.41, -1.5), Vector3(1.4, 0.14, 0.16), Pen.METAL)
	Shapes.box(m, Vector3(0, 0.9, 0.98), Vector3(1.6, 0.18, 0.18), Pen.METAL)
	# The narrow high hood with its grille, lamps and smoke pipe.
	# A little lower than the full tractor's: the prize's larger head reaches down to here.
	Shapes.box(m, Vector3(0, 1.115, -1.25), Vector3(0.98, 0.73, 1.4), c)
	m.quad([Vector3(-0.33, 0.86, -1.96), Vector3(0.33, 0.86, -1.96), Vector3(0.33, 1.44, -1.96),
		Vector3(-0.33, 1.44, -1.96)], Pen.METAL, Vector3.FORWARD)
	for x: float in [-0.34, 0.34]:
		Shapes.box(m, Vector3(x, 1.54, -1.8), Vector3(0.28, 0.28, 0.2), Pen.CREAM)
	Shapes.box(m, Vector3(0.28, 1.93, -1.55), Vector3(0.24, 0.9, 0.24), Pen.DARK)
	Shapes.box(m, Vector3(0.28, 2.47, -1.55), Vector3(0.34, 0.18, 0.34), Pen.METAL)
	Shapes.box(m, Vector3(0, 0.97, 0.35), Vector3(1.24, 0.5, 1.6), c)
	for x: float in [-0.72, 0.72]:
		_fender(m, Vector3(x, 0.75, 0.98), 0.85, c)
		Shapes.box(m, Vector3(x * 0.8, 1.0, 0.1), Vector3(0.34, 0.14, 0.14), c.darkened(0.3))
	Shapes.box(m, Vector3(0, 0.92, 1.52), Vector3(0.34, 0.24, 0.96), Pen.DARK)


# A lip of two flat pieces ahead of the top of a wheel.
static func _fender(m: Pen, hub: Vector3, radius: float, color: Color) -> void:
	var across := Vector3(0.21, 0, 0)
	for i in 2:
		var a := deg_to_rad(-92.0 + 16.0 * i)
		var b := deg_to_rad(-92.0 + 16.0 * (i + 1))
		var from := hub + Vector3(0, cos(a), sin(a)) * radius
		var to := hub + Vector3(0, cos(b), sin(b)) * radius
		m.quad([from - across, from + across, to + across, to - across], color,
			Vector3(0, cos((a + b) * 0.5), sin((a + b) * 0.5)))


static func motorcycle(m: Pen, c: Color) -> void:
	var hub := Vector3(0, 0.853, -1.15)
	for x: float in [-0.45, 0.45]:
		Shapes.tube(m, [Vector3(x, 0.853, -1.15), Vector3(x * 0.8, 1.25, -1.04)], Vector2(0.12, 0.12), Pen.METAL, 4)
	Shapes.box(m, hub, Vector3(1.02, 0.18, 0.18), Pen.METAL)
	# The handlebar, low enough to be under the toy's chin in the picture.
	Shapes.box(m, Vector3(0, 1.25, -1.02), Vector3(2.0, 0.16, 0.16), Pen.METAL)
	for x: float in [-1.02, 1.02]:
		Shapes.box(m, Vector3(x, 1.25, -1.02), Vector3(0.34, 0.26, 0.26), Pen.DARK)
	Shapes.box(m, Vector3(0, 1.38, -1.32), Vector3(0.56, 0.52, 0.46), c)
	Shapes.cap(m, Vector3(0, 1.38, -1.61), Vector3.FORWARD, Vector2(0.22, 6), Pen.CREAM)
	# The fender: flat pieces over the front wheel.
	for i in 3:
		var a := deg_to_rad(-65.0 + 20.0 * i)
		var b := deg_to_rad(-65.0 + 20.0 * (i + 1))
		var from := hub + Vector3(0, cos(a), sin(a)) * 0.96
		var to := hub + Vector3(0, cos(b), sin(b)) * 0.96
		var across := Vector3(0.28, 0, 0)
		m.quad([from - across, from + across, to + across, to - across], c, Vector3(0, cos(a), sin(a)))
	_bike_rear(m, c)


static func _bike_rear(m: Pen, c: Color) -> void:
	# The tank, its top under the toy's chin.
	m.ball(Vector3(0, 1.08, -0.22), Vector3(0.66, 0.4, 0.78), c, Vector2i(6, 3))
	Shapes.box(m, Vector3(0, 0.66, 0.15), Vector3(0.74, 0.5, 0.74), Pen.METAL)
	for x: float in [-0.44, 0.44]:
		Shapes.box(m, Vector3(x, 0.72, 0.15), Vector3(0.16, 0.5, 1.0), c)
		Shapes.tube(m, [Vector3(x * 1.25, 0.38, -0.1), Vector3(x * 1.35, 0.58, 1.9)], Vector2(0.11, 0.17),
			Pen.METAL, 4)
	Shapes.box(m, Vector3(0, 1.08, 0.66), Vector3(0.86, 0.3, 1.3), Pen.DARK)
	Shapes.taper(m, Vector4(0.9, 0.56, 0.8, 1.42), Vector4(1.98, 0.3, 1.02, 1.36), c)
	Shapes.box(m, Vector3(0, 0.52, 1.25), Vector3(1.4, 0.14, 0.14), Pen.METAL)


static func jet(m: Pen, c: Color) -> void:
	var y := Full.JET_Y
	Shapes.tube(m, [Vector3(0, y, -0.9), Vector3(0, y, 1.1)], Vector2(0.66, 0.66), c, 8)
	Shapes.tube(m, [Vector3(0, y, -0.9), Vector3(0, y, -1.75)], Vector2(0.66, 0.36), c, 8)
	Shapes.cap(m, Vector3(0, y, -1.75), Vector3.FORWARD, Vector2(0.36, 8), Pen.METAL)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.78
		Shapes.tube(m, [Vector3(x, y, -0.5), Vector3(x, y, 0.75)], Vector2(0.38, 0.22), c.darkened(0.3), 6)
		Shapes.cap(m, Vector3(x, y, -0.5), Vector3.FORWARD, Vector2(0.38, 6), Pen.METAL)
		_wings(m, side, c)
	_nozzle(m)
	for z: float in [-1.05, 1.15]:
		Shapes.box(m, Vector3(0, 0.46, z), Vector3(1.8, 0.12, 0.14), Pen.METAL)


# Swept wings in front with pale tips, and low cream planes at the tail with tips in the player's color.
static func _wings(m: Pen, side: float, c: Color) -> void:
	m.slab([Vector3(side * 0.4, 1.04, -1.85), Vector3(side * 1.18, 1.04, -1.45),
		Vector3(side * 1.18, 1.04, -0.8), Vector3(side * 0.4, 1.04, -0.75)],
		[Vector3(side * 0.4, 1.24, -1.85), Vector3(side * 1.18, 1.18, -1.45),
		Vector3(side * 1.18, 1.18, -0.8), Vector3(side * 0.4, 1.24, -0.75)], c)
	m.quad([Vector3(side * 1.24, 1.02, -1.5), Vector3(side * 1.24, 1.02, -0.78), Vector3(side * 1.24, 1.26, -0.78),
		Vector3(side * 1.24, 1.26, -1.5)], Pen.CREAM, Vector3(side, 0, 0))
	m.quad([Vector3(side * 1.08, 1.2, -1.47), Vector3(side * 1.24, 1.2, -1.47), Vector3(side * 1.24, 1.2, -0.8),
		Vector3(side * 1.08, 1.2, -0.8)], Pen.CREAM)
	m.slab([Vector3(side * 0.5, 0.96, 0.85), Vector3(side * 0.5, 0.96, 1.5),
		Vector3(side * 0.62, 0.96, 1.5), Vector3(side * 0.62, 0.96, 0.85)],
		[Vector3(side * 1.06, 1.34, 1.4), Vector3(side * 1.06, 1.34, 1.95),
		Vector3(side * 1.2, 1.34, 1.95), Vector3(side * 1.2, 1.34, 1.4)], Pen.CREAM)
	m.quad([Vector3(side * 1.0, 1.46, 1.4), Vector3(side * 1.23, 1.46, 1.4), Vector3(side * 1.23, 1.46, 1.98),
		Vector3(side * 1.0, 1.46, 1.98)], c)


# The nozzle with its orange and yellow flame, and the post of the key.
static func _nozzle(m: Pen) -> void:
	var y := Full.NOZZLE_Y
	Shapes.tube(m, [Vector3(0, y, 1.05), Vector3(0, y, 1.52)], Vector2(0.58, 0.76), Pen.METAL, 8)
	Shapes.cap(m, Vector3(0, y, 1.52), Vector3.BACK, Vector2(0.76, 8), Pen.METAL)
	Shapes.tube(m, [Vector3(0, y, 1.53), Vector3(0, y, 1.86)], Vector2(0.6, 0.0), Pen.ORANGE, 6)
	Shapes.tube(m, [Vector3(0, y, 1.54), Vector3(0, y, 2.0)], Vector2(0.38, 0.0), Pen.YELLOW, 6)
	Shapes.box(m, Vector3(0, 1.47, 1.46), Vector3(0.2, 0.18, 0.16), Pen.METAL)
