## What lies on the ground: the street with its pavement, and one lot's lawn.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")

const LAWN := Color("#9ad58c")
const PAVING := Color("#f3ead6")
## How far a lot reaches back from its front edge at z 0.
const DEEP := 8.4
## The far and near edges (z) of the pavement and of the street in front of the lots.
const PAVEMENT_Z := Vector2(0.5, 1.7)
const STREET_Z := Vector2(1.9, 5.7)
## The street runs out of every picture.
const WAY := 200.0


static func street(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	var pave := PAVEMENT_Z
	var road := STREET_Z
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


## A lawn of one unit's width, to be stretched to its lot: mown in bands from front to back.
static func lawn(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	var front := 0.5
	var band := (DEEP + 0.3) / 7.0
	for k in 7:
		_patch(m, Vector3(0, 0.05, front - band * (k + 0.5)), Vector2(1.0, band),
			LAWN if k % 2 == 0 else LAWN.lightened(0.07))
	return m.mesh(kit.material)


static func _patch(m: Models.Mesher, middle: Vector3, size: Vector2, color: Color) -> void:
	var x := Vector3(size.x * 0.5, 0, 0)
	var z := Vector3(0, 0, size.y * 0.5)
	m.quad([middle - x - z, middle + x - z, middle + x + z, middle - x + z], color)
