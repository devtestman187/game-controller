## Around the tower: the carved sun on its stalk, the two meadows, and the round base with its grass and path.
extends RefCounted

const Plan := preload("res://scripts/shape/models/windmill_plan.gd")
const Mesher := preload("res://scripts/shape/models/block_mesher.gd")

const STALK := Color("#8FA9C0")


## A carved sun: a twelve-sided face and twelve rays with a ridge.
static func sun(m: Mesher) -> void:
	m.part = Plan.SUN
	var middle := Plan.PARTS["sun"]
	m.place = Transform3D(Basis.IDENTITY, middle)
	var rays := Plan.ORANGE.lerp(Plan.YELLOW, 0.5)
	for i in 12:
		var way := TAU * i / 12.0
		var tip := _flat(Vector2.from_angle(way) * (8.6 if i % 2 == 0 else 7.7))
		var a := _flat(Vector2.from_angle(way - 0.258) * 5.5)
		var b := _flat(Vector2.from_angle(way + 0.258) * 5.5)
		for face: float in [1.0, -1.0]:
			var ridge := _flat(Vector2.from_angle(way) * 5.2) + Vector3(0, 0, 0.85 * face)
			m.tri([a, tip, ridge], Vector3.ZERO, rays)
			m.tri([b, tip, ridge], Vector3.ZERO, rays)
	m.place = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), middle)
	var disk := Plan.ORANGE
	m.lathe([Vector2(0.0, -2.6), Vector2(3.9, -2.4), Vector2(5.6, -0.9), Vector2(5.6, 0.9), Vector2(3.9, 2.4),
		Vector2(0.0, 2.6)], [disk, disk, disk, disk.lightened(0.1), disk], 12, true, PI / 12)
	m.place = Transform3D.IDENTITY


static func _flat(p: Vector2) -> Vector3:
	return Vector3(p.x, p.y, 0.0)


## A bed with straight sides and a second step behind; side is -1 for the left one.
static func _bed(m: Mesher, side: float, color: Color) -> void:
	m.place = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)
	var low: Array[Vector2] = [Vector2(8.4, 13.2), Vector2(14.0, 14.0), Vector2(18.4, 10.4), Vector2(20.9, 4.6),
		Vector2(20.7, -2.6), Vector2(17.4, -6.4), Vector2(9.6, -6.4)]
	var high: Array[Vector2] = [Vector2(12.6, 7.4), Vector2(14.6, 7.4), Vector2(17.2, 5.2), Vector2(18.6, 1.6),
		Vector2(17.8, -3.0), Vector2(15.6, -5.0), Vector2(11.6, -5.0)]
	m.prism(_mirrored(low, side), Vector3(0.3, 3.0, 0.5), color)
	m.prism(_mirrored(high, side), Vector3(2.8, 4.8, 0.5), color.lightened(0.06))
	m.place = Transform3D.IDENTITY


static func _mirrored(line: Array[Vector2], side: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in line:
		out.append(Vector2(p.x * side, -p.y))
	return out


## The green piece: a meadow with daisies.
static func meadow_left(m: Mesher) -> void:
	m.part = Plan.MEADOW_LEFT
	_bed(m, -1.0, Plan.GREEN)
	for at: Vector3 in [Vector3(-10.4, 3.0, 11.6), Vector3(-15.6, 3.0, 10.0), Vector3(-19.0, 3.0, 3.4),
			Vector3(-14.0, 4.8, 5.4), Vector3(-16.4, 4.8, 0.0)]:
		var facing := Basis(Quaternion(Vector3.BACK, Vector3(at.x * 0.02, 1.0, 0.85).normalized()))
		m.place = Transform3D(facing, at + Vector3(0, 0.9, 0))
		var petals := PackedVector2Array()
		for i in 12:
			petals.append(Vector2.from_angle(TAU * i / 12.0) * (1.75 if i % 2 == 0 else 1.05))
		m.prism(petals, Vector3(-0.5, 0.25, 0.0), Color.WHITE, false, true)
		m.prism(Mesher.ring_points(Vector2.ZERO, 0.75, 6), Vector3(0.2, 0.65, 0.2), Plan.YELLOW)
	m.place = Transform3D.IDENTITY


## The purple piece: rows of lavender.
static func meadow_right(m: Mesher) -> void:
	m.part = Plan.MEADOW_RIGHT
	_bed(m, 1.0, Plan.PURPLE.darkened(0.08))
	var bloom := Plan.PURPLE.lightened(0.36)
	for at: Vector3 in [Vector3(9.6, 3.0, 11.6), Vector3(12.8, 3.0, 12.0), Vector3(15.9, 3.0, 9.8),
			Vector3(18.0, 3.0, 6.6), Vector3(19.4, 3.0, 2.6), Vector3(13.6, 4.8, 5.9), Vector3(16.2, 4.8, 4.0),
			Vector3(13.6, 4.8, 1.8), Vector3(16.6, 4.8, 0.4), Vector3(14.6, 4.8, -2.6)]:
		m.place = Transform3D(Basis(Vector3.UP, at.x), at)
		m.lathe([Vector2(0.45, -0.2), Vector2(1.05, 1.0), Vector2(0.0, 3.3)], [bloom.darkened(0.1), bloom], 5, true)
	m.place = Transform3D.IDENTITY


## The round base (a ring in the winner's color), its grass, the path to the door and the sun's stalk.
static func base(m: Mesher) -> void:
	m.part = Plan.EXTRA
	_ring_and_grass(m)
	_path(m)
	_stalk(m)


static func _ring_and_grass(m: Mesher) -> void:
	var wood := Plan.TIMBER
	var grass := Plan.GREEN.lerp(Color("#B9DDA8"), 0.55)
	m.accent = 1.0
	m.lathe([Vector2(23.9, -4.6), Vector2(24.6, -3.9), Vector2(24.6, -0.6)], [wood], 36)
	m.accent = 1.22
	m.lathe([Vector2(24.6, -0.6), Vector2(23.9, 0.1), Vector2(21.9, 0.1)], [wood.lightened(0.18)], 36)
	m.accent = 0.0
	# The grass's edge is in the ring's shade: a lighter one reads as a pale rim between a colored ring and the grass.
	m.lathe([Vector2(21.9, 0.1), Vector2(21.6, 0.5), Vector2(9.0, 0.5)], [grass.darkened(0.18), grass], 36)


static func _path(m: Mesher) -> void:
	m.place = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)
	m.prism([Vector2(-4.4, -15.9), Vector2(-4.0, -18.2), Vector2(0.2, -18.4), Vector2(0.6, -15.9)],
		Vector3(0.3, 0.95, 0.25), Plan.SAND.lightened(0.45))
	m.prism([Vector2(1.1, -15.9), Vector2(0.8, -18.6), Vector2(3.6, -18.3), Vector2(4.6, -15.9)],
		Vector3(0.3, 0.9, 0.25), Plan.SAND.lightened(0.3))
	m.prism([Vector2(-3.2, -18.8), Vector2(-2.8, -21.1), Vector2(2.6, -21.1), Vector2(3.0, -19.0)],
		Vector3(0.3, 0.9, 0.25), Plan.SAND.lightened(0.38))
	m.place = Transform3D.IDENTITY


static func _stalk(m: Mesher) -> void:
	var foot := Vector3(20.6, 0.3, -5.0)
	var bend := Vector3(29.4, 10.0, -2.0)
	var top := Plan.PARTS["sun"] - Vector3(0, 6.0, 0)
	var path := PackedVector3Array()
	for i in 8:
		var t := i / 7.0
		path.append(foot.lerp(bend, t).lerp(bend.lerp(top, t), t))
	m.rod(path, 0.52, STALK, 6)
