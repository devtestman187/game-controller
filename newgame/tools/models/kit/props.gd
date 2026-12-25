## Things more than one finished model has: the sun and its stalk, a daisy, a lit window and the trophy's pennant. The
## caller sets the mesher's part first.
extends RefCounted

const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Palette := preload("res://tools/models/kit/palette.gd")
const Shapes := preload("res://tools/models/kit/shapes.gd")


## A carved sun around at: a twelve-sided face and twelve rays with a ridge. colors is (rays, face, the face's front);
## disk is the face's lathe profile as (radius, toward the front); rays is (long tip, short tip, root, ridge, ridge's
## rise), the first four as distances from the middle.
static func sun(m: Mesher, at: Vector3, colors: Array[Color], disk: PackedVector2Array, rays: Array[float]) -> void:
	var was := m.place
	m.place = was * Transform3D(Basis.IDENTITY, at)
	for i in 12:
		var way := TAU * i / 12.0
		var tip := _flat(Vector2.from_angle(way) * (rays[0] if i % 2 == 0 else rays[1]))
		var a := _flat(Vector2.from_angle(way - 0.258) * rays[2])
		var b := _flat(Vector2.from_angle(way + 0.258) * rays[2])
		for face: float in [1.0, -1.0]:
			var ridge := _flat(Vector2.from_angle(way) * rays[3]) + Vector3(0, 0, rays[4] * face)
			m.tri([a, tip, ridge], Vector3.ZERO, colors[0])
			m.tri([b, tip, ridge], Vector3.ZERO, colors[0])
	m.place = was * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at)
	m.lathe(disk, [colors[1], colors[1], colors[1], colors[2], colors[1]], 12, true, PI / 12)
	m.place = was


static func _flat(p: Vector2) -> Vector3:
	return Vector3(p.x, p.y, 0.0)


## The thin rod that holds a sun: a curve from foot to top that is pulled toward bend.
static func stalk(m: Mesher, foot: Vector3, bend: Vector3, top: Vector3, radius: float) -> void:
	var path := PackedVector3Array()
	for i in 8:
		var t := i / 7.0
		path.append(foot.lerp(bend, t).lerp(bend.lerp(top, t), t))
	m.rod(path, radius, Palette.STALK, 6)


## Lies on the stand's grass; at is (x, z).
static func daisy(m: Mesher, at: Vector2) -> void:
	var was := m.place
	m.place = was * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(at.x, 0.5, at.y))
	var petals := PackedVector2Array()
	for i in 12:
		petals.append(Vector2.from_angle(TAU * i / 12.0) * (1.9 if i % 2 == 0 else 1.1))
	m.prism(petals, Vector3(0.0, 0.6, 0.0), Color.WHITE)
	m.prism(Mesher.ring_points(Vector2.ZERO, 0.8, 6), Vector3(0.5, 1.05, 0.2), Palette.YELLOW)
	m.place = was


## A lit window with a cross, 8.4 wide and 10.4 high, around x with its lower edge at sill, on a wall whose face is at
## z = wall in the mesher's place.
static func window(m: Mesher, x: float, sill: float, wall: float) -> void:
	Shapes.relief(m, Vector4(x - 4.2, x + 4.2, sill, sill + 10.4), Vector2(wall, wall + 1.1), Palette.CREAM)
	m.glow = 1.0
	Shapes.relief(m, Vector4(x - 3.2, x + 3.2, sill + 1.2, sill + 9.2), Vector2(wall + 0.8, wall + 1.45), Palette.WARM)
	m.glow = 0.0
	var cross := Vector2(wall + 1.3, wall + 1.9)
	Shapes.relief(m, Vector4(x - 0.45, x + 0.45, sill + 1.2, sill + 9.2), cross, Palette.TIMBER)
	Shapes.relief(m, Vector4(x - 3.2, x + 3.2, sill + 4.8, sill + 5.7), cross, Palette.TIMBER)


## Only on a trophy: a pole at "at" from height pole.x to pole.y with a pennant in the winner's color, seen from both
## sides. cloth is four edges from the pole outward, each (x, top, bottom, z) from "at"; color shows with no winner.
static func pennant(m: Mesher, at: Vector3, pole: Vector2, cloth: PackedVector4Array, color: Color) -> void:
	m.trophy_only = 1.0
	m.rod([at + Vector3(0, pole.x, 0), at + Vector3(0, pole.y, 0)], 0.6, Palette.CREAM, 6)
	for face: float in [1.0, -1.0]:
		for i in 3:
			var from := cloth[i]
			var to := cloth[i + 1]
			m.accent = 1.0 if i != 1 else 1.12
			# The point far behind says which way this side of the cloth looks.
			m.quad([at + Vector3(from.x, from.y, from.w), at + Vector3(to.x, to.y, to.w),
				at + Vector3(to.x, to.z, to.w), at + Vector3(from.x, from.z, from.w)],
				at + Vector3(0, from.y, -60.0 * face), color)
	m.accent = 0.0
	m.trophy_only = 0.0
