## The light bodies of the semi truck, the car, the electric car and the F1 car, and the few-triangle shapes that
## all light bodies are made of. `c` is the player's ink. Nose toward -Z.
extends RefCounted

const Pen := preload("res://scripts/vehicles/vehicle_pen.gd")


## A box without its lower face, which is never seen.
static func box(m: Pen, center: Vector3, size: Vector3, color: Color) -> void:
	var h := size * 0.5
	block(m, Vector4(center.x, center.z, h.x, h.z), Vector2(center.y - h.y, center.y + h.y), color)


## A box without its lower face; `plan` is (x, z, half width, half length), `height` (low, high).
static func block(m: Pen, plan: Vector4, height: Vector2, color: Color) -> void:
	var round_it: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var outline: Array[Vector2] = []
	for k in round_it:
		outline.append(Vector2(plan.x + k.x * plan.z, plan.y + k.y * plan.w))
	prism(m, outline, height, color)


## A flat outline (x, z) raised from height.x to height.y, its lower face left out.
static func prism(m: Pen, outline: Array[Vector2], height: Vector2, color: Color) -> void:
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	for p in outline:
		low.append(Vector3(p.x, height.x, p.y))
		high.append(Vector3(p.x, height.y, p.y))
	m.slab(low, high, color)


## A rectangle with its corners cut off: half is (half width, half length), about z = `middle`.
static func cut(half: Vector2, corner: float, middle: float) -> Array[Vector2]:
	var x := half.x
	var z := half.y
	var out: Array[Vector2] = [Vector2(x, z - corner), Vector2(x - corner, z), Vector2(corner - x, z),
		Vector2(-x, z - corner), Vector2(-x, corner - z), Vector2(corner - x, -z), Vector2(x - corner, -z),
		Vector2(x, corner - z)]
	for i in out.size():
		out[i].y += middle
	return out


## A tapered box along z: each end is (z, half width, low y, high y).
static func taper(m: Pen, front: Vector4, back: Vector4, color: Color) -> void:
	m.slab([Vector3(-front.y, front.z, front.x), Vector3(front.y, front.z, front.x),
		Vector3(back.y, back.z, back.x), Vector3(-back.y, back.z, back.x)],
		[Vector3(-front.y, front.w, front.x), Vector3(front.y, front.w, front.x),
		Vector3(back.y, back.w, back.x), Vector3(-back.y, back.w, back.x)], color)


## The round side of a bar from ends[0] to ends[1], without its flat ends; radii is (at the first, at the last).
static func tube(m: Pen, ends: Array[Vector3], radii: Vector2, color: Color, sides: int) -> void:
	var turn := Basis(Quaternion(Vector3.UP, (ends[1] - ends[0]).normalized()))
	for i in sides:
		var a := turn * Vector3(cos(TAU * i / sides), 0, sin(TAU * i / sides))
		var b := turn * Vector3(cos(TAU * (i + 1) / sides), 0, sin(TAU * (i + 1) / sides))
		m.tri([ends[0] + a * radii.x, ends[0] + b * radii.x, ends[1] + b * radii.y], color, [a, b, b])
		if radii.y > 0.0:
			m.tri([ends[0] + a * radii.x, ends[1] + b * radii.y, ends[1] + a * radii.y], color, [a, b, a])


## A flat end facing `out`, which is along x or z; shape is (radius, corners).
static func cap(m: Pen, center: Vector3, out: Vector3, shape: Vector2, color: Color) -> void:
	var turn := Basis(Quaternion(Vector3.UP, out))
	var sides := int(shape.y)
	var ring: Array[Vector3] = []
	for i in sides:
		ring.append(center + turn * (Vector3(cos(TAU * i / sides), 0, sin(TAU * i / sides)) * shape.x))
	for i in range(1, sides - 1):
		m.flat(ring[0], ring[i], ring[i + 1], color, out)


static func truck(m: Pen, c: Color) -> void:
	box(m, Vector3(0, 0.6, -0.1), Vector3(1.4, 0.3, 3.6), Pen.DARK)
	box(m, Vector3(0, 1.15, -1.4), Vector3(1.5, 1.0, 1.05), c)
	_grille(m, Vector2(0.48, 1.1), -1.94, Vector2(0.72, 1.48))
	box(m, Vector3(0, 0.62, -1.9), Vector3(2.2, 0.28, 0.2), Pen.METAL)
	prism(m, cut(Vector2(1.05, 0.72), 0.22, -0.2), Vector2(0.75, 1.5), c)
	# The two exhaust pipes stand behind the cab and well out: ahead of it they crossed the toy's muzzle.
	for x: float in [-1.26, 1.26]:
		box(m, Vector3(x, 1.55, 0.92), Vector3(0.24, 1.5, 0.22), Pen.METAL)
	box(m, Vector3(0, 0.85, 0.92), Vector3(2.52, 0.14, 0.14), Pen.METAL)
	# The trailer with its cream roof, clear of the driver's head.
	box(m, Vector3(0, 0.79, 1.5), Vector3(2.34, 0.22, 0.94), Pen.DARK)
	box(m, Vector3(0, 1.08, 1.53), Vector3(2.34, 0.42, 0.9), c)
	box(m, Vector3(0, 1.34, 1.53), Vector3(2.38, 0.1, 0.94), Pen.CREAM)


# A metal front face with two cream lamps; half is (half width, middle y), lamps (x, y).
static func _grille(m: Pen, half: Vector2, z: float, lamps: Vector2) -> void:
	_front(m, Vector3(0, half.y, z), Vector2(half.x, 0.38), Pen.METAL)
	for x: float in [-lamps.x, lamps.x]:
		_front(m, Vector3(x, lamps.y, z - 0.03), Vector2(0.14, 0.14), Pen.CREAM)


# A flat rectangle facing ahead.
static func _front(m: Pen, at: Vector3, half: Vector2, color: Color) -> void:
	m.quad([at + Vector3(-half.x, -half.y, 0), at + Vector3(half.x, -half.y, 0), at + Vector3(half.x, half.y, 0),
		at + Vector3(-half.x, half.y, 0)], color, Vector3.FORWARD)


static func car(m: Pen, c: Color) -> void:
	prism(m, cut(Vector2(0.88, 1.9), 0.4, 0.05), Vector2(0.45, 1.12), c.darkened(0.3))
	prism(m, cut(Vector2(0.58, 0.67), 0.25, -1.25), Vector2(1.05, 1.42), c)
	taper(m, Vector4(0.86, 0.75, 1.05, 1.42), Vector4(1.9, 0.68, 1.05, 1.36), c)
	for z: float in [-1.25, 1.25]:
		for x: float in [-0.96, 0.96]:
			_guard(m, Vector3(x, 0.55, z), c)
	# The windshield's frame, ahead of the toy's head.
	for x: float in [-0.76, 0.76]:
		box(m, Vector3(x, 1.36, -1.1), Vector3(0.1, 0.5, 0.1), Pen.METAL)
	box(m, Vector3(0, 1.58, -1.1), Vector3(1.64, 0.11, 0.11), Pen.METAL)
	_grille(m, Vector2(0.3, 0.95), -1.93, Vector2(0.62, 1.12))
	for z: float in [-1.9, 1.9]:
		box(m, Vector3(0, 0.56, z), Vector3(1.9, 0.18, 0.18), Pen.METAL)
	# The spare wheel on the trunk.
	tube(m, [Vector3(-0.56, 1.02, 1.74), Vector3(-0.56, 1.02, 1.98)], Vector2(0.42, 0.42), Pen.DARK, 8)
	cap(m, Vector3(-0.56, 1.02, 1.98), Vector3.BACK, Vector2(0.42, 8), Pen.DARK)
	cap(m, Vector3(-0.56, 1.02, 2.0), Vector3.BACK, Vector2(0.2, 6), Pen.CREAM)


# A round mudguard in three flat pieces over the wheel at `hub`.
static func _guard(m: Pen, hub: Vector3, color: Color) -> void:
	var across := Vector3(0.23, 0, 0)
	for i in 3:
		var a := deg_to_rad(-66.0 + 44.0 * i)
		var b := deg_to_rad(-66.0 + 44.0 * (i + 1))
		var from := hub + Vector3(0, cos(a), sin(a)) * 0.68
		var to := hub + Vector3(0, cos(b), sin(b)) * 0.68
		m.quad([from - across, from + across, to + across, to - across], color,
			Vector3(0, cos((a + b) * 0.5), sin((a + b) * 0.5)))


static func electric(m: Pen, c: Color) -> void:
	prism(m, cut(Vector2(1.04, 1.96), 0.7, 0.0), Vector2(0.34, 1.02), c)
	prism(m, cut(Vector2(0.86, 0.86), 0.45, -1.02), Vector2(0.9, 1.4), c)
	m.ball(Vector3(0, 0.98, 1.15), Vector3(0.92, 0.5, 0.8), c, Vector2i(8, 2), PI * 0.5)
	# The yellow bolts on dark grounds: on the nose, and on both sides.
	prism(m, cut(Vector2(0.62, 0.62), 0.36, -1.08), Vector2(1.38, 1.44), Pen.DARK)
	_bolt(m, Vector3(0, 1.46, -1.08), Basis.IDENTITY, 0.8)
	for side: float in [-1.0, 1.0]:
		var x := side * 1.06
		m.quad([Vector3(x, 0.32, -0.5), Vector3(x, 0.32, 0.5), Vector3(x, 1.04, 0.5), Vector3(x, 1.04, -0.5)],
			Pen.DARK, Vector3(side, 0, 0))
		var turn := Basis(Vector3.BACK, -side * PI / 2.0) * Basis(Vector3.UP, side * PI / 2.0)
		_bolt(m, Vector3(side * 1.08, 0.68, 0.0), turn, 0.55)
	_front(m, Vector3(0, 0.62, -1.97), Vector2(0.62, 0.08), Pen.CREAM)
	# The plug on its cord.
	box(m, Vector3(-0.58, 1.34, 1.55), Vector3(0.6, 0.24, 0.24), Pen.DARK)
	box(m, Vector3(-0.89, 1.22, 1.6), Vector3(0.69, 0.54, 0.61), Pen.CREAM)
	for x: float in [-1.06, -0.72]:
		box(m, Vector3(x, 1.22, 1.944), Vector3(0.14, 0.31, 0.11), Pen.METAL)


# A lightning bolt as three flat pieces on a surface: `turn`'s Y is the way it faces, its Z the way the tip points.
static func _bolt(m: Pen, at: Vector3, turn: Basis, size: float) -> void:
	var pieces: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(-0.06, -0.76), Vector2(0.46, -0.76), Vector2(0.06, -0.14), Vector2(-0.46, 0.14)]),
		PackedVector2Array([Vector2(-0.46, 0.14), Vector2(0.06, -0.14), Vector2(0.46, -0.14), Vector2(-0.04, 0.14)]),
		PackedVector2Array([Vector2(-0.04, 0.14), Vector2(0.46, -0.14), Vector2(-0.26, 0.78)])]
	for piece in pieces:
		var corners := PackedVector3Array()
		for p in piece:
			corners.append(at + turn * (Vector3(p.x, 0, p.y) * size))
		for i in range(1, corners.size() - 1):
			m.flat(corners[0], corners[i], corners[i + 1], Pen.YELLOW, turn.y)


static func f1(m: Pen, c: Color) -> void:
	taper(m, Vector4(-1.98, 0.17, 0.45, 0.72), Vector4(-0.55, 0.52, 0.4, 1.15), c)
	box(m, Vector3(0, 0.815, 0.35), Vector3(1.2, 0.87, 1.8), c)
	taper(m, Vector4(1.2, 0.46, 0.5, 1.32), Vector4(1.98, 0.22, 0.75, 1.12), c)
	for x: float in [-0.74, 0.74]:
		box(m, Vector3(x, 0.65, 0.12), Vector3(0.46, 0.5, 1.02), c)
	box(m, Vector3(0, 0.38, -1.78), Vector3(2.3, 0.12, 0.42), Pen.CREAM)
	for x: float in [-1.12, 1.12]:
		box(m, Vector3(x, 0.5, -1.78), Vector3(0.12, 0.36, 0.46), c)
		box(m, Vector3(x, 1.28, 1.75), Vector3(0.12, 0.44, 0.48), c)
	for x: float in [-0.5, 0.5]:
		box(m, Vector3(x, 1.2, 1.78), Vector3(0.1, 0.3, 0.18), Pen.DARK)
	box(m, Vector3(0, 1.36, 1.8), Vector3(2.16, 0.14, 0.38), c)
	box(m, Vector3(0, 1.43, 1.93), Vector3(2.16, 0.08, 0.12), Pen.CREAM)
	for z: float in [-1.15, 1.15]:
		box(m, Vector3(0, 0.55 if z < 0 else 0.62, z), Vector3(1.75, 0.09, 0.14), Pen.METAL)
