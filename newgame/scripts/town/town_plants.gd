## The small repeated things of the town as meshes: trees, bushes and flowers, and the painted shade under them.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## Where the light comes from in the approved pictures: the front, over the left shoulder.
const SUN_WAY := Vector3(0.5, -0.95, -0.85)
## How much darker painted shade is than the ground it lies on.
const SHADE_DARK := 0.17
const BLOOMS: Array[Color] = [Color("#ff9ebb"), Color("#ffe066"), Color("#c9a7f5"), Color("#ffffff")]
const BLOOM_HEART := Color("#ffb020")


static func shaded(ground: Color) -> Color:
	return ground.darkened(SHADE_DARK)


## The approved tree, with its shade: for the few that stand near the camera.
static func tree(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.cylinder(Vector3(0, 0.6, 0), Vector3(0.3, 0.22, 1.2), Kit.WOOD, 6)
	m.ball(Vector3(0, 2.0, 0), Vector3(1.3, 1.2, 1.3), Kit.LEAVES, Vector2i(10, 6))
	m.ball(Vector3(0.2, 3.0, 0.1), Vector3(0.8, 0.75, 0.8), Kit.LEAVES.lightened(0.12), Vector2i(8, 5))
	m.disc(Vector3(0.5, 0.05, -0.8), Vector2(1.2, 1.1), shaded(Kit.GRASS))
	return m.mesh(kit.material)


## The same tree for the woods, about 70 triangles: the one that passed on the TV.
static func far_tree(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.cylinder(Vector3(0, 0.6, 0), Vector3(0.3, 0.22, 1.2), Kit.WOOD, 4)
	m.ball(Vector3(0, 2.0, 0), Vector3(1.3, 1.2, 1.3), Kit.LEAVES, Vector2i(6, 4))
	m.ball(Vector3(0.2, 3.0, 0.1), Vector3(0.8, 0.75, 0.8), Kit.LEAVES.lightened(0.12), Vector2i(5, 3))
	return m.mesh(kit.material)


static func bush(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.disc(Vector3(0.2, 0.05, -0.3), Vector2(1.05, 0.7), shaded(Kit.GRASS))
	m.ball(Vector3(-0.3, 0.45, 0), Vector3(0.65, 0.55, 0.65), Kit.LEAVES, Vector2i(8, 5))
	m.ball(Vector3(0.4, 0.35, 0.15), Vector3(0.5, 0.42, 0.5), Kit.LEAVES.lightened(0.12), Vector2i(8, 5))
	return m.mesh(kit.material)


## A little bed of three flowers, for a corner of a lawn.
static func flowers(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	for k in 3:
		var at := Vector3((k - 1) * 0.48, 0, 0.16 if k == 1 else -0.08)
		m.ball(at + Vector3(0, 0.08, 0), Vector3(0.24, 0.14, 0.22), Kit.LEAVES, Vector2i(5, 3))
		m.cylinder(at + Vector3(0, 0.2, 0), Vector3(0.04, 0.03, 0.26), Kit.LEAVES.darkened(0.15), 3)
		for i in 5:
			var a := TAU * i / 5.0
			m.ball(at + Vector3(cos(a) * 0.12, 0.34, sin(a) * 0.12), Vector3(0.11, 0.07, 0.11), BLOOMS[k], Vector2i(4, 2))
		m.ball(at + Vector3(0, 0.39, 0), Vector3.ONE * 0.08, BLOOM_HEART, Vector2i(4, 2))
	return m.mesh(kit.material)


## The soft shade on a lawn of a thing with a round foot, drawn out away from the sun. Scale it with the thing.
static func shade(kit: Kit, radius: float, height: float, ground: Color) -> ArrayMesh:
	# Shorter than the sun's own shade, so that it stays by its thing.
	var reach := Vector2(SUN_WAY.x, SUN_WAY.z).normalized() * height * 0.5
	var side := reach.angle()
	var line: Array[Vector3] = []
	for i in 9:
		var a := side + PI / 2.0 + PI * i / 8.0
		line.append(Vector3(cos(a), 0, sin(a)) * radius)
	for i in 9:
		var a := side - PI / 2.0 + PI * i / 8.0
		line.append(Vector3(reach.x, 0, reach.y) + Vector3(cos(a), 0, sin(a)) * radius * 0.8)
	var m := Models.Mesher.new()
	for i in range(1, line.size() - 1):
		m.flat(line[0], line[i], line[i + 1], shaded(ground), Vector3.UP)
	return m.mesh(kit.material)
