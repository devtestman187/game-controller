## What lies on the ground: the grass, the street with its pavement, the green with its pond across it, and one lot's
## lawn and fence parts.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Layout := preload("res://scripts/town/town_layout.gd")
const Plants := preload("res://scripts/town/town_plants.gd")

const LAWN := Color("#9ad58c")
const PAVING := Color("#f3ead6")
const FENCE_RAIL := Color("#efe6d6")
const SAND := Color("#e9dcb8")
const WATER := Color("#7fc4ea")
const GLINT := Color("#b5e0f6")
const PAD := Color("#5fae68")
const PEBBLE := Color("#d3cbbb")
## The street runs out of every picture.
const WAY := 200.0
## The end's square reaches past the picture's lower edge; its joints are this far apart.
const SQUARE_TO := 34.0
const SQUARE_STONE := 2.4
const POND := Vector3(0.0, 0.03, 9.6)


static func grass(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	_patch(m, Vector3.ZERO, Vector2(400, 300), Kit.GRASS)
	return m.mesh(kit.material)


static func street(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	var pave := Layout.PAVEMENT_Z
	var road := Layout.STREET_Z
	_patch(m, Vector3(0, 0.03, (pave.x + pave.y) * 0.5), Vector2(WAY, pave.y - pave.x), PAVING)
	_patch(m, Vector3(0, 0.04, (road.x + road.y) * 0.5), Vector2(WAY, road.y - road.x), Kit.ROAD)
	for edge: float in [road.x - 0.1, road.y + 0.1]:
		m.box(Vector3(0, 0.08, edge), Vector3(WAY, 0.16, 0.2), Kit.WHITE)
	# Dashes down the middle and joints across the pavement.
	for i in 60:
		_patch(m, Vector3(-59.0 + i * 2.0, 0.06, (road.x + road.y) * 0.5), Vector2(1.0, 0.16), Kit.WHITE)
		_patch(m, Vector3(-58.0 + i * 2.0, 0.045, (pave.x + pave.y) * 0.5), Vector2(0.05, pave.y - pave.x),
			PAVING.darkened(0.08))
	return m.mesh(kit.material)


## The square before the street at the end of the party, so that no empty lawn lies under the champions.
static func square(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	var from := Layout.STREET_Z.y + 0.2
	_patch(m, Vector3(0, 0.035, (from + SQUARE_TO) * 0.5), Vector2(WAY, SQUARE_TO - from), PAVING)
	var rows := int((SQUARE_TO - from) / SQUARE_STONE)
	for k in rows:
		_patch(m, Vector3(0, 0.05, from + SQUARE_STONE * (k + 0.7)), Vector2(WAY, 0.07), PAVING.darkened(0.08))
	return m.mesh(kit.material)


static func pond(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.disc(POND, Vector2(7.0, 2.4), SAND, 24)
	m.disc(POND + Vector3(0, 0.02, 0), Vector2(6.4, 2.0), WATER, 24)
	m.disc(POND + Vector3(-1.8, 0.03, -0.5), Vector2(1.6, 0.3), GLINT, 12)
	for pad: Vector3 in [Vector3(2.6, 0.04, 0.5), Vector3(3.5, 0.04, -0.2), Vector3(-3.6, 0.04, 0.7)]:
		m.disc(POND + pad, Vector2(0.45, 0.32), PAD, 8)
	m.ball(POND + Vector3(2.6, 0.14, 0.5), Vector3(0.14, 0.11, 0.14), Plants.BLOOMS[0], Vector2i(6, 3))
	for k in 12:
		var a := TAU * k / 12.0 + 0.2
		m.ball(POND + Vector3(cos(a) * 6.7, 0.05, sin(a) * 2.2), Vector3(0.28, 0.18, 0.24), PEBBLE, Vector2i(5, 3))
	return m.mesh(kit.material)


## A lawn of one unit's width, to be stretched to its lot: mown in bands from front to back.
static func lawn(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	var front := 0.5
	var band := (Layout.DEEP + 0.3) / 7.0
	for k in 7:
		_patch(m, Vector3(0, 0.05, front - band * (k + 0.5)), Vector2(1.0, band),
			LAWN if k % 2 == 0 else LAWN.lightened(0.07))
	return m.mesh(kit.material)


static func picket(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.box(Vector3(0, 0.42, 0), Vector3(0.2, 0.84, 0.13), Kit.WHITE)
	m.cylinder(Vector3(0, 0.92, 0), Vector3(0.14, 0.0, 0.18), Kit.WHITE, 4, Basis(Vector3.UP, PI / 4.0))
	return m.mesh(kit.material)


## The two rails of one unit of fence along x, and the strip of shade at its foot; stretched to the fence's length.
static func rail(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	for y: float in [0.32, 0.62]:
		m.box(Vector3(0, y, 0), Vector3(1.0, 0.1, 0.08), FENCE_RAIL)
	_patch(m, Vector3(0, 0.065, -0.2), Vector2(1.0, 0.34), Plants.shaded(LAWN))
	return m.mesh(kit.material)


static func _patch(m: Models.Mesher, middle: Vector3, size: Vector2, color: Color) -> void:
	var x := Vector3(size.x * 0.5, 0, 0)
	var z := Vector3(0, 0, size.y * 0.5)
	m.quad([middle - x - z, middle + x - z, middle + x + z, middle - x + z], color)
