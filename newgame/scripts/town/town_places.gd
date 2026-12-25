## Where the town's repeated pieces go for a layout: lawns, fences, flowers, houses, woods, trees and bushes.
extends RefCounted

const Layout := preload("res://scripts/town/town_layout.gd")
const Lot := preload("res://scripts/town/town_lot.gd")

## A lawn stops this far short of the middle between two lots, where their shared fence stands.
const LAWN_GAP := 0.12
const PICKET_EVERY := 0.62
## The side fences reach this far forward of a lot's front edge.
const FENCE_FRONT := 0.2
## Houses stand this far apart in a row long enough for every camera, whatever the number of lots.
const HOUSE_APART := 6.4
## Houses are numbered from minus this to this.
const HOUSES_EACH_WAY := 7
const HOUSE_Z := -13.2
const HOUSE_SCALE := 1.25
## The trees of one house's stretch of the woods: x from the house, z, size.
const WOOD_TREES: Array[Vector3] = [Vector3(3.2, -12.4, 0.95), Vector3(0.8, -18.0, 1.35), Vector3(-2.4, -19.4, 1.2),
	Vector3(3.8, -22.6, 1.3), Vector3(0.6, -26.0, 1.3), Vector3(-2.6, -29.4, 1.3), Vector3(2.2, -33.0, 1.35)]
## The x of the trees on the green across the street.
const GREEN_X: Array[float] = [-22.0, -16.5, -10.5, 10.5, 16.5, 22.0]


static func _at(x: float, z: float, size := 1.0) -> Transform3D:
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3(x, 0, z))


static func lawns(layout: Layout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var width := layout.apart - LAWN_GAP * 2.0
	for lot in layout.lots:
		out.append(Transform3D(Basis.from_scale(Vector3(width, 1, 1)), Vector3(lot.middle_x, 0, 0)))
	return out


static func flowers(layout: Layout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var in_from_side := layout.apart * 0.5 - 1.0
	for lot in layout.lots:
		for side: float in [-1.0, 1.0]:
			out.append(_at(lot.middle_x + side * in_from_side, -Layout.DEEP + 0.55))
	return out


# Each fence as two ends: behind every lot, left of every lot and right of the last.
static func _fences(layout: Layout) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var half := layout.apart * 0.5 - LAWN_GAP
	for lot in layout.lots:
		out.append(PackedVector3Array([Vector3(lot.middle_x - half, 0, -Layout.DEEP),
			Vector3(lot.middle_x + half, 0, -Layout.DEEP)]))
	for i in layout.count + 1:
		var x := (i - layout.count * 0.5) * layout.apart
		# The outer two stand on their lot's side of the edge, as far in as the lawn ends.
		x += LAWN_GAP * (0.0 if i > 0 and i < layout.count else (1.0 if i == 0 else -1.0))
		out.append(PackedVector3Array([Vector3(x, 0, -Layout.DEEP), Vector3(x, 0, FENCE_FRONT)]))
	return out


static func _turn(along: Vector3) -> Basis:
	return Basis(Vector3.UP, atan2(-along.z, along.x))


static func pickets(layout: Layout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for ends in _fences(layout):
		var along := ends[1] - ends[0]
		var gaps := maxi(1, roundi(along.length() / PICKET_EVERY))
		for i in gaps + 1:
			out.append(Transform3D(_turn(along), ends[0] + along * i / gaps))
	return out


static func rails(layout: Layout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for ends in _fences(layout):
		var along := ends[1] - ends[0]
		out.append(Transform3D(_turn(along) * Basis.from_scale(Vector3(along.length(), 1, 1)),
			(ends[0] + ends[1]) * 0.5))
	return out


## The houses whose roof is the color number `roof` of `roofs`.
static func houses(roof: int, roofs: int) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in range(-HOUSES_EACH_WAY, HOUSES_EACH_WAY + 1):
		if posmod(i, roofs) == roof:
			out.append(_at((i + 0.5) * HOUSE_APART, HOUSE_Z, HOUSE_SCALE))
	return out


static func woods() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in range(-HOUSES_EACH_WAY, HOUSES_EACH_WAY + 1):
		for tree in WOOD_TREES:
			out.append(_at((i + 0.5) * HOUSE_APART + tree.x, tree.y, tree.z))
	return out


## The near trees: three at each end of the row of lots and six on the green.
static func trees(layout: Layout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		for k in 3:
			out.append(_at(side * (layout.row_half() + 2.6 + k * 3.4), -5.4 - (k % 2) * 1.8, 1.05))
	# The green lies before the champions at the end of the party.
	for x in GREEN_X if layout.end == null else []:
		out.append(_at(x, 9.0 + absf(x) * 0.05))
	return out


static func bushes(layout: Layout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		for k in 3:
			out.append(_at(side * (layout.row_half() + 1.6 + k * 2.6), -1.6 - (k % 2) * 3.4, 1.1))
	# At the end they are hardly seen, and their triangles pay for the champions' cups.
	for i: int in range(-HOUSES_EACH_WAY, HOUSES_EACH_WAY + 1) if layout.end == null else []:
		out.append(_at((i + 0.5) * HOUSE_APART - 2.2, -10.6, 0.8))
	for x in GREEN_X if layout.end == null else []:
		out.append(_at(x + 2.6, 8.2, 0.9))
	return out
