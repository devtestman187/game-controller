## The rally road before the title's towers, in one mesh: the bank down from their lawn, the road with its curbs, and
## the flowering verge in front. It lies below the lawn, so that no driver covers a trophy floor: the lawn ends at
## z = SPAN.x, where the bank takes over and this mesh carries everything from there toward the camera.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## What the mesh covers in depth: from the lawn's edge, where the bank begins, to the near edge of the near curb.
const SPAN := Vector2(3.6, 11.0)
## How high the road lies; the lawn is at 0.
const Y := -2.0
## Where the bank meets the road's level, and the asphalt between its two curbs.
const BANK_END_Z := 5.4
const ASPHALT := Vector2(5.8, 10.8)
## Past every picture, so that the road never shows an end; curbs and flowers stop sooner, out of sight.
const HALF_X := 90.0
const CURB_HALF_X := 32.0
## The white dashes along the middle of the road, three units apart, as far as the curbs.
const DASHES := 22
## The lawn in front of the road reaches under the camera, so no screen's corner shows sky below it.
const VERGE_Z := 60.0
## Where bushes stand in that lawn, each with blossoms at its foot: beside and between the buttons.
const FRONT: Array[Vector2] = [Vector2(-21, 15), Vector2(-15.5, 19), Vector2(-9.5, 14.4), Vector2(-3, 20.5),
	Vector2(3.5, 14.6), Vector2(9.5, 20), Vector2(14.5, 15), Vector2(19.5, 18.5)]
## Red and cream curbs, the earth beside the asphalt and the two greens of bank and verge.
const CURB_RED := Color("#e8574a")
const EARTH := Color("#d9bd86")
const BANK := Color("#77bb60")
const VERGE := Color("#9ad07f")
const BLOSSOMS: Array[Color] = [Color("#ffffff"), Color("#ffd447"), Color("#ff9ec4")]


static func mesh(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	# The bank, with a light lip where it leaves the lawn.
	_band(m, Vector2(SPAN.x, SPAN.x + 0.22), Vector2(0.0, -0.12), VERGE.lightened(0.12))
	_band(m, Vector2(SPAN.x + 0.22, BANK_END_Z), Vector2(-0.12, Y), BANK)
	_band(m, Vector2(BANK_END_Z, ASPHALT.x), Vector2(Y, Y), EARTH)
	_band(m, ASPHALT, Vector2(Y, Y), Kit.ROAD)
	_band(m, Vector2(ASPHALT.y, VERGE_Z), Vector2(Y, Y), VERGE)
	_add_curbs(m)
	var middle := (ASPHALT.x + ASPHALT.y) * 0.5
	for i in DASHES:
		var x := -CURB_HALF_X + i * 3.0
		m.quad([Vector3(x, Y + 0.02, middle - 0.09), Vector3(x + 1.5, Y + 0.02, middle - 0.09),
			Vector3(x + 1.5, Y + 0.02, middle + 0.09), Vector3(x, Y + 0.02, middle + 0.09)], Kit.WHITE)
	_add_green(m)
	return m.mesh(kit.material)


## A strip across the whole width: z.x at height y.x to z.y at height y.y.
static func _band(m: Models.Mesher, z: Vector2, y: Vector2, color: Color) -> void:
	m.quad([Vector3(-HALF_X, y.x, z.x), Vector3(HALF_X, y.x, z.x), Vector3(HALF_X, y.y, z.y),
		Vector3(-HALF_X, y.y, z.y)], color)


## Red and cream in turn, a top and the face toward us. One pair is worked out and then only copied along.
static func _add_curbs(m: Models.Mesher) -> void:
	var high := Y + 0.12
	var pair := Models.Mesher.new()
	for i in 2:
		var color := CURB_RED if i == 0 else Kit.WHITE
		for z: float in [ASPHALT.x, ASPHALT.y]:
			pair.quad([Vector3(i, high, z - 0.2), Vector3(i + 1, high, z - 0.2), Vector3(i + 1, high, z + 0.2),
				Vector3(i, high, z + 0.2)], color)
			pair.quad([Vector3(i, high, z + 0.2), Vector3(i + 1, high, z + 0.2), Vector3(i + 1, Y, z + 0.2),
				Vector3(i, Y, z + 0.2)], color.darkened(0.2), Vector3.BACK)
	var copy := pair.mesh(null)
	for i in int(CURB_HALF_X):
		m.add_mesh(copy, Transform3D(Basis.IDENTITY, Vector3(-CURB_HALF_X + i * 2.0, 0, 0)))


## Five pointed petals round a middle, standing up to face the camera.
static func _flower(color: Color) -> ArrayMesh:
	var m := Models.Mesher.new()
	var heart := Color("#f2913d") if color != BLOSSOMS[2] else Color("#ffd447")
	for i in 5:
		var a := TAU * i / 5.0
		var tip := Vector3(sin(a), cos(a), 0) * 0.3
		var left := Vector3(sin(a - 0.62), cos(a - 0.62), 0) * 0.19
		var right := Vector3(sin(a + 0.62), cos(a + 0.62), 0) * 0.19
		m.flat(Vector3.ZERO, left, tip, color, Vector3.BACK)
		m.flat(Vector3.ZERO, tip, right, color, Vector3.BACK)
		var next := Vector3(sin(a + TAU / 5.0), cos(a + TAU / 5.0), 0) * 0.09
		var here := Vector3(sin(a), cos(a), 0) * 0.09
		m.flat(Vector3(0, 0, 0.02), here + Vector3(0, 0, 0.02), next + Vector3(0, 0, 0.02), heart, Vector3.BACK)
	return m.mesh(null)


## Two balls of leaves, the large and the small one with these corners round and rings.
static func _bush(large: Vector2i, small: Vector2i) -> ArrayMesh:
	var bush := Models.Mesher.new()
	bush.ball(Vector3.ZERO, Vector3(0.75, 0.55, 0.5), Kit.LEAVES, large)
	bush.ball(Vector3(0.6, -0.15, 0.2), Vector3(0.45, 0.36, 0.35), Kit.LEAVES.lightened(0.12), small)
	return bush.mesh(null)


## Bushes and blossoms on the bank, and blossoms in the verge: spread by the golden ratio, the same every time. The
## bank's bushes are far off, behind the road, and coarser than the ones in front.
static func _add_green(m: Models.Mesher) -> void:
	var far_clump := _bush(Vector2i(6, 3), Vector2i(5, 3))
	var clump := _bush(Vector2i(7, 4), Vector2i(6, 3))
	var blossoms: Array[ArrayMesh] = []
	for color in BLOSSOMS:
		blossoms.append(_flower(color))
	for i in 12:
		var share := fposmod(i * 0.618, 1.0)
		var at := Vector3(-27.0 + i * 4.8 + share, -0.95 - share * 0.35, 4.55 + share * 0.3)
		m.add_mesh(far_clump, Transform3D(Basis.IDENTITY, at))
	for i in 24:
		var share := fposmod(i * 0.618, 1.0)
		var down := 0.15 + 0.75 * fposmod(i * 0.381, 1.0)
		var at := Vector3(-27.0 + i * 2.3 + share, Y * down, lerpf(SPAN.x + 0.22, BANK_END_Z, down) + 0.1)
		m.add_mesh(blossoms[i % 3], Transform3D(Basis.IDENTITY, at))
	for i in 14:
		var share := fposmod(i * 0.618, 1.0)
		var at := Vector3(-26.0 + i * 4.0 + share * 2.0, Y + 0.18, 11.9 + share * 1.6)
		m.add_mesh(blossoms[(i + 1) % 3], Transform3D(Basis.IDENTITY, at))
	for i in FRONT.size():
		var foot := Vector3(FRONT[i].x, Y, FRONT[i].y)
		m.add_mesh(clump, Transform3D(Basis.from_scale(Vector3.ONE * (1.5 + 0.2 * (i % 3))), foot))
		for k in 2:
			var by := foot + Vector3(1.9 - k * 3.3, 0.35, 0.6 + k * 0.3)
			m.add_mesh(blossoms[(i + k) % 3], Transform3D(Basis.from_scale(Vector3.ONE * 1.5), by))
