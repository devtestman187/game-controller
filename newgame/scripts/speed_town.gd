## The speed scene's standing world: ground, road, ramps and the town with its baked shade, plus the trees and bushes.
extends RefCounted

const Track := preload("res://scripts/track.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")


static func ground(m: Models.Mesher) -> void:
	m.quad([Vector3(-200, 0, -150), Vector3(200, 0, -150), Vector3(200, 0, 150), Vector3(-200, 0, 150)], Kit.GRASS)


static func road(m: Models.Mesher) -> void:
	var half := Track.ROAD_HALF
	var steps := 160
	for i in steps:
		var a := Track.LAP * i / steps
		var b := Track.LAP * (i + 1) / steps
		Kit.strip(m, a, b, Vector3(-half - 0.35, half + 0.35, 0.02), Color("#6d6a62"))
		Kit.strip(m, a, b, Vector3(-half, half, 0.04), Kit.ROAD)
	for i in 32:
		var a := Track.LAP * i / 32.0
		Kit.strip(m, a, a + 1.8, Vector3(-0.12, 0.12, 0.06), Kit.WHITE)
	for row in 2:
		for i in 8:
			var left := -half + i * half / 4.0
			var from := Track.FINISH + row * 0.7
			Kit.strip(m, from, from + 0.7, Vector3(left, left + half / 4.0, 0.08),
				Kit.INK if (i + row) % 2 == 0 else Kit.WHITE)


static func ramps(m: Models.Mesher) -> void:
	for ramp in Track.RAMPS:
		_ramp(m, ramp.at, ramp.side)


static func town(m: Models.Mesher) -> void:
	m.disc(Vector3(0, 0.02, 0), Vector2(7.0, 4.0), Kit.PLAZA, 24)
	_fountain(m)
	var lots: Array[Vector3] = [Vector3(-13.5, 0, -3.8), Vector3(-8.5, 0, -4.6), Vector3(0, 0, -5.8),
		Vector3(8.5, 0, -4.6), Vector3(13.5, 0, -3.8), Vector3(-13.5, 0, 3.4), Vector3(13.5, 0, 3.4),
		Vector3(-7.5, 0, 4.6)]
	for i in lots.size():
		house(m, lots[i], PlayerColors.COLORS[(i + 2) % PlayerColors.COLORS.size()], 2.6 + 0.3 * (i % 3))
	_bench(m)
	_fence(m, Vector2(-19.7, -7.9), Vector2(19.7, -7.9))
	_fence(m, Vector2(-19.7, 7.9), Vector2(19.7, 7.9))


## Trees and bushes, each repeated from one mesh.
static func plants(kit: Kit, parent: Node) -> void:
	var trees := _standing_at([Vector2(-18, -6), Vector2(-18.5, 0), Vector2(-17.5, 6), Vector2(18, -6),
		Vector2(18.5, 0.5), Vector2(17.5, 6), Vector2(-4.5, -6.5), Vector2(4.5, -6.5), Vector2(0, 6),
		Vector2(-30, -16), Vector2(-31, -5), Vector2(-30, 9), Vector2(30, -14), Vector2(31, 2), Vector2(29, 14),
		Vector2(-14, -20), Vector2(3, -19.5), Vector2(18, -20)])
	kit.multi(tree_mesh(kit), "Trees", trees, false, parent)
	var bushes := _standing_at([Vector2(-16, -7), Vector2(-11, -7), Vector2(11, -7), Vector2(16, -7),
		Vector2(-16, 7), Vector2(-3.5, 6.8), Vector2(3.5, 6.8), Vector2(16, 7), Vector2(-10, 0), Vector2(10, 0),
		Vector2(-29, 1), Vector2(29, -6), Vector2(-7, -19), Vector2(11, -19), Vector2(-24, -17), Vector2(25, -17)])
	kit.multi(bush_mesh(kit), "Bushes", bushes, false, parent)


static func _standing_at(spots: Array[Vector2]) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for at in spots:
		out.append(Transform3D(Basis.IDENTITY, Vector3(at.x, 0, at.y)))
	return out


static func _ramp(m: Models.Mesher, at: float, side: float) -> void:
	var near := 0.0
	var far := side * Track.ROAD_HALF
	var end := at + Track.RAMP_LENGTH
	var high := Track.RAMP_HEIGHT
	var deep := Color("#5b3f98")
	var a := Kit.on_road(at, near, 0.08)
	var b := Kit.on_road(at, far, 0.08)
	var c := Kit.on_road(end, far, high)
	var d := Kit.on_road(end, near, high)
	m.quad([a, b, c, d], Color("#8e6bd1"))
	var c0 := Kit.on_road(end, far, 0.0)
	var d0 := Kit.on_road(end, near, 0.0)
	var forward: Vector3 = Track.at(at).forward
	var inward: Vector3 = Track.at(at).inward
	m.quad([d, c, c0, d0], deep, forward)
	m.flat(b, c0, c, deep, inward * side)
	m.flat(a, d0, d, deep, -inward * side)
	_ramp_arrows(m, at, far * 0.5)


## Two arrows up the ramp's slope.
static func _ramp_arrows(m: Models.Mesher, at: float, middle: float) -> void:
	var high := Track.RAMP_HEIGHT
	for k in 2:
		var u := 0.25 + 0.35 * k
		for wing: float in [-1.0, 1.0]:
			var tip := Kit.on_road(at + (u + 0.25) * Track.RAMP_LENGTH, middle, high * (u + 0.25) + 0.12)
			var tail := Kit.on_road(at + u * Track.RAMP_LENGTH, middle + wing * 0.9, high * u + 0.12)
			var back := Kit.on_road(at + (u - 0.12) * Track.RAMP_LENGTH, middle + wing * 0.9, high * (u - 0.12) + 0.12)
			var notch := Kit.on_road(at + (u + 0.13) * Track.RAMP_LENGTH, middle, high * (u + 0.13) + 0.12)
			m.quad([tip, tail, back, notch], Kit.WHITE)


## The fountain, on its shade.
static func _fountain(m: Models.Mesher) -> void:
	var water := Color("#6fb7e9")
	m.disc(Vector3(0.4, 0.04, 0.3), Vector2(2.0, 2.0), Kit.PLAZA.darkened(0.18))
	m.cylinder(Vector3(0, 0.3, 0), Vector3(1.7, 1.7, 0.6), Kit.CREAM, 14)
	m.cylinder(Vector3(0, 0.62, 0), Vector3(1.4, 1.4, 0.08), water, 14)
	m.cylinder(Vector3(0, 1.1, 0), Vector3(0.3, 0.22, 1.1), Kit.CREAM, 8)
	m.ball(Vector3(0, 1.8, 0), Vector3.ONE * 0.45, water, Vector2i(8, 5))


## A bench stand on the last lot.
static func _bench(m: Models.Mesher) -> void:
	m.disc(Vector3(8.2, 0.04, 5.0), Vector2(2.0, 1.0), Kit.GRASS.darkened(0.2))
	m.box(Vector3(7.6, 0.6, 4.6), Vector3(3.0, 0.25, 0.9), Kit.WOOD)
	m.box(Vector3(7.6, 1.1, 4.2), Vector3(3.0, 0.6, 0.2), Kit.WOOD)
	for x: float in [6.4, 8.8]:
		m.box(Vector3(x, 0.25, 4.6), Vector3(0.25, 0.5, 0.8), Kit.INK)


static func house(m: Models.Mesher, at: Vector3, roof: Color, width: float) -> void:
	var depth := 2.4
	var wall := 2.0
	m.disc(at + Vector3(0.9, 0.04, 0.8), Vector2(width * 0.75, depth * 0.75), Kit.GRASS.darkened(0.2), 16)
	m.box(at + Vector3(0, wall * 0.5, 0), Vector3(width, wall, depth), Kit.CREAM)
	_roof(m, at + Vector3(0, wall, 0), Vector2(width * 0.5 + 0.25, depth * 0.5 + 0.25), roof)
	var front := at + Vector3(0, 0, depth * 0.5 + 0.03)
	m.box(front + Vector3(0, 0.6, 0), Vector3(0.6, 1.2, 0.06), Kit.WOOD)
	for side: float in [-1.0, 1.0]:
		m.box(front + Vector3(side * width * 0.3, 1.2, 0), Vector3(0.55, 0.55, 0.06), Color("#7cc8f8"))


## A gable roof over the middle of the wall tops; half is its half width and half depth.
static func _roof(m: Models.Mesher, at: Vector3, half: Vector2, color: Color) -> void:
	var ridge_left := at + Vector3(-half.x, 1.3, 0)
	var ridge_right := at + Vector3(half.x, 1.3, 0)
	for side: float in [-1.0, 1.0]:
		m.quad([at + Vector3(-half.x, 0, side * half.y), at + Vector3(half.x, 0, side * half.y), ridge_right,
			ridge_left], color, Vector3(0, 1, side))
	for end: float in [-1.0, 1.0]:
		var ridge := ridge_right if end > 0.0 else ridge_left
		m.flat(at + Vector3(end * half.x, 0, -half.y), at + Vector3(end * half.x, 0, half.y), ridge,
			color.darkened(0.2), Vector3(end, 0, 0))


static func _fence(m: Models.Mesher, from: Vector2, to: Vector2) -> void:
	var a := Vector3(from.x, 0, from.y)
	var b := Vector3(to.x, 0, to.y)
	var posts := int(a.distance_to(b) / 2.0)
	for i in posts + 1:
		var p := a.lerp(b, float(i) / posts)
		m.box(p + Vector3(0, 0.45, 0), Vector3(0.25, 0.9, 0.25), Kit.CREAM)
	m.box((a + b) * 0.5 + Vector3(0, 0.65, 0), Vector3(a.distance_to(b), 0.16, 0.1), Kit.CREAM)
	m.quad([a + Vector3(0, 0.03, 0.1), b + Vector3(0, 0.03, 0.1), b + Vector3(0.3, 0.03, 0.55),
		a + Vector3(0.3, 0.03, 0.55)], Kit.GRASS.darkened(0.18))


static func tree_mesh(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.disc(Vector3(0.9, 0.05, 0.7), Vector2(1.5, 1.1), Kit.GRASS.darkened(0.2))
	m.cylinder(Vector3(0, 0.6, 0), Vector3(0.3, 0.22, 1.2), Kit.WOOD, 6)
	m.ball(Vector3(0, 2.0, 0), Vector3(1.3, 1.2, 1.3), Kit.LEAVES, Vector2i(10, 6))
	m.ball(Vector3(0.2, 3.0, 0.1), Vector3(0.8, 0.75, 0.8), Kit.LEAVES.lightened(0.12), Vector2i(8, 5))
	return m.mesh(kit.material)


static func bush_mesh(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.disc(Vector3(0.45, 0.05, 0.35), Vector2(1.1, 0.75), Kit.GRASS.darkened(0.2))
	m.ball(Vector3(-0.3, 0.45, 0), Vector3(0.65, 0.55, 0.65), Kit.LEAVES, Vector2i(8, 5))
	m.ball(Vector3(0.4, 0.35, 0.15), Vector3(0.5, 0.42, 0.5), Kit.LEAVES.lightened(0.12), Vector2i(8, 5))
	return m.mesh(kit.material)
