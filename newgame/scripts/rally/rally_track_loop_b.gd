## What is authored for loop B, the wide loop of the approved look: corners, board, items, ramps, rabbit crossing and
## drift corners. Spots are written as in the look sketch (tiles, y down, the loop's box from (0, 0) to (14.9, 8.4));
## `at` gives the progress of the centerline point nearest such a spot once it is on the board.
extends RefCounted

const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const CornerSpec := preload("res://scripts/rally/rally_corner.gd")
const RampSpec := preload("res://scripts/rally/rally_ramp.gd")
const Rounding := preload("res://scripts/rally/rally_rounding.gd")

const BOARD_TILES := Vector2i(18, 12)
## Centers the loop's box on the board: (18 - 14.9) / 2 and (12 - 8.4) / 2.
const SHIFT := Vector2(1.55, 1.8)
## The corners clockwise on screen: x, y, and the radius they are rounded with. A bend is at least 1.6 tiles; the
## spline through the points wavers a little around an arc, so none is asked under 1.7, and the sketch's tighter bends
## are a little wider here.
const CORNERS: Array[Vector3] = [
	Vector3(0.0, 0.0, 1.9), Vector3(7.6, 0.0, 1.7), Vector3(10.0, 2.4, 1.7), Vector3(14.9, 2.4, 1.9),
	Vector3(14.9, 8.4, 1.9), Vector3(7.2, 8.4, 1.7), Vector3(7.2, 3.2, 1.7), Vector3(3.8, 3.2, 1.7),
	Vector3(3.8, 8.4, 1.7), Vector3(0.0, 8.4, 1.9),
]
## The hedge's one run along the outside, clockwise, from one spot of the road's middle (x, y) to another (z, w): open
## only at the bottom. The rule's walls (rally_edges.gd) and the drawn hedge both read it.
const HEDGE_RUN := Vector4(3.09, 8.08, 7.90, 8.08)
## The middle of the bend whose grass is shallower, so that cutting it does not pay (rally_edges.gd).
const SHALLOW_BEND := Vector2(7.2, 3.2)
## The spot of the bottom straight below the whale's pool: the grass is shallower there, so that no car reaches the
## pool's stone (rally_edges.gd).
const BESIDE_POOL := Vector2(11.15, 8.4)
## The start line, on the left straight; the cars wait below it.
const START := Vector2(0.0, 2.3)
## Where the rabbit crosses the left straight.
const RABBIT_SPOT := Vector2(0.0, 5.2)
## How long the racing line holds a drift in the wide bends, as in loop A's first one.
const DRIFT_HOLD_S := 0.7


static func waypoints() -> Array[RallyVec]:
	return Rounding.loop(CORNERS, START, SHIFT)


## In the order the road passes them. Loop A's kinds, in about its numbers per tile; none where the start rows wait.
static func items(at: Callable) -> Array[ItemSpec]:
	var out: Array[ItemSpec] = []
	for one: Array in [
			[ItemSpec.Kind.CONE, 0.6, 0.5, 0.4], [ItemSpec.Kind.BOLT, 2.4, 0.0, -0.5],
			[ItemSpec.Kind.PAD, 4.4, 0.0, 0.0], [ItemSpec.Kind.BOLT, 9.0, 1.4, -0.4],
			[ItemSpec.Kind.SHIELD, 11.0, 2.4, 0.0], [ItemSpec.Kind.BOLT, 12.0, 2.4, 0.5],
			[ItemSpec.Kind.PUDDLE, 14.9, 4.5, -0.3], [ItemSpec.Kind.PAD, 14.9, 5.4, 0.0],
			[ItemSpec.Kind.BOLT, 14.9, 6.3, 0.4], [ItemSpec.Kind.BOLT, 13.0, 8.4, -0.4],
			[ItemSpec.Kind.CONE, 11.6, 8.4, 0.5], [ItemSpec.Kind.PUDDLE, 7.2, 6.4, -0.3],
			[ItemSpec.Kind.BOLT, 7.2, 5.0, 0.4], [ItemSpec.Kind.CONE, 5.5, 3.2, -0.5],
			[ItemSpec.Kind.PUDDLE, 3.8, 5.0, 0.3], [ItemSpec.Kind.BOLT, 3.8, 6.0, -0.4],
			# A little left of the middle: the fourth start row waits on the right, just behind this bolt.
			[ItemSpec.Kind.PAD, 1.9, 8.4, 0.0], [ItemSpec.Kind.BOLT, 0.0, 6.2, -0.2],
			[ItemSpec.Kind.CONE, 0.0, 7.2, -0.5]]:
		out.append(ItemSpec.new(one[0], _progress(at, one[1], one[2]), one[3]))
	return out


## One on the top straight and one on the bottom straight, both on the south half, where the picture has them. The top
## straight ends at x 6.9 and the bottom one (heading left) at x 8.9. No jump is longer than 1 tile, the usual one, so
## every jump lands before the bend. That puts the top ramp a tile before the picture's.
static func ramps(at: Callable) -> Array[RampSpec]:
	return [
		RampSpec.new(_progress(at, 5.8, 0.0), 1.0, 1.0),
		RampSpec.new(_progress(at, 10.0, 8.4), -1.0, 1.0),
	]


## The four widest bends, at their middles: the arc's center, then 1.9 out along the diagonal.
static func corners(at: Callable) -> Array[CornerSpec]:
	var out: Array[CornerSpec] = []
	for apex: Vector2 in [Vector2(0.556, 0.556), Vector2(14.344, 2.956), Vector2(14.344, 7.844),
			Vector2(0.556, 7.844)]:
		out.append(CornerSpec.new(_progress(at, apex.x, apex.y), CornerSpec.Turn.RIGHT, true, DRIFT_HOLD_S))
	return out


static func _progress(at: Callable, x: float, y: float) -> float:
	return at.call(Vector2(x, y) + SHIFT)
