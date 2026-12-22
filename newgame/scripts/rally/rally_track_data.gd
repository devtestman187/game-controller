## What is authored for loop A: the control points, items, corners and rabbit crossing (tile units, y grows down).
extends RefCounted

const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const CornerSpec := preload("res://scripts/rally/rally_corner.gd")
const RampSpec := preload("res://scripts/rally/rally_ramp.gd")

## Loop A's board, width by height, and the road 2 tiles wide, as in today's RallyRules.
const LOOP_A_BOARD_TILES := Vector2i(14, 14)
const ROAD_WIDTH_TILES := 2.0
## Where along the loop (arc length, tiles) the rabbit crosses the road.
const LOOP_A_RABBIT_PROGRESS_TILES := 33.28

## x, y pairs of the closed centerline, clockwise on screen, from the start line at the foot of the top-left bend (the
## cars wait on the left straight behind it). They follow the midline of the approved mockup's road ribbon (top
## straight, a dip, the top-right hairpin, the right-hand bend, the short bottom straight, the left S-bend), with every
## bend rounded to a centerline radius of at least 1.6 tiles.
const LOOP_A_POINTS_TILES: PackedFloat64Array = [
	1.70, 3.70, 1.77, 3.18, 1.97, 2.70, 2.29, 2.29, 2.70, 1.97,
	3.18, 1.77, 3.70, 1.70, 4.40, 1.70, 5.10, 1.70, 5.68, 1.77,
	6.22, 1.98, 6.70, 2.31, 7.08, 2.75, 7.47, 3.19, 7.95, 3.52,
	8.49, 3.73, 9.07, 3.80, 9.78, 3.80, 10.50, 3.80, 11.02, 3.87,
	11.50, 4.07, 11.91, 4.39, 12.23, 4.80, 12.43, 5.28, 12.50, 5.80,
	12.50, 6.60, 12.43, 7.14, 12.22, 7.65, 11.88, 8.08, 11.45, 8.42,
	10.94, 8.63, 10.40, 8.70, 9.86, 8.77, 9.35, 8.98, 8.92, 9.32,
	8.58, 9.75, 8.37, 10.26, 8.24, 10.74, 8.03, 11.25, 7.70, 11.68,
	7.26, 12.02, 6.76, 12.23, 6.21, 12.30, 5.83, 12.30, 5.31, 12.23,
	4.81, 12.01, 4.40, 11.66, 4.09, 11.19, 3.94, 10.79, 3.79, 10.47,
	3.43, 9.98, 2.95, 9.59, 2.56, 9.37, 2.22, 9.09, 1.92, 8.67,
	1.74, 8.16, 1.70, 7.43, 1.70, 6.68, 1.70, 5.94, 1.70, 5.19,
	1.70, 4.45, 1.70, 3.95,
]


static func loop_a_waypoints() -> Array[RallyVec]:
	var out: Array[RallyVec] = []
	for i in range(0, LOOP_A_POINTS_TILES.size(), 2):
		out.append(RallyVec.new(LOOP_A_POINTS_TILES[i], LOOP_A_POINTS_TILES[i + 1]))
	return out


## In the order that the traces and the cars' taken lists count them.
static func loop_a_items() -> Array[ItemSpec]:
	return [
		ItemSpec.new(ItemSpec.Kind.CONE, 0.3, 0.4),
		ItemSpec.new(ItemSpec.Kind.BOLT, 3.9, -0.5),
		ItemSpec.new(ItemSpec.Kind.CONE, 6.5, 0.5),
		ItemSpec.new(ItemSpec.Kind.BOLT, 7.7, 0.5),
		ItemSpec.new(ItemSpec.Kind.PAD, 9.9),
		ItemSpec.new(ItemSpec.Kind.BOLT, 13.7, -0.5),
		ItemSpec.new(ItemSpec.Kind.SHIELD, 14.1),
		ItemSpec.new(ItemSpec.Kind.PUDDLE, 18.6, -0.3),
		ItemSpec.new(ItemSpec.Kind.BOLT, 21.1, 0.4),
		ItemSpec.new(ItemSpec.Kind.PAD, 26.1),
		ItemSpec.new(ItemSpec.Kind.CONE, 29.1, -0.5),
		ItemSpec.new(ItemSpec.Kind.BOLT, 30.6, -0.4),
		ItemSpec.new(ItemSpec.Kind.PUDDLE, 31.3, 0.3),
		ItemSpec.new(ItemSpec.Kind.BOLT, 34.3, 0.5),
	]


## One ramp on each long straight, each on the half away from the next bolt, so jumping is a choice. The first ends
## before the line's bend and clears the rabbit; the second is on the top straight. The first lip sits so that a 1 tile
## jump lands 0.12 past the rabbit's reach, which a car turned a little on the way up still clears.
static func loop_a_ramps() -> Array[RampSpec]:
	return [
		RampSpec.new(32.8, -1.0, 2.0),
		RampSpec.new(2.9, 1.0, 2.1),
	]


## The four largest turns: the top-left bend, the top-right hairpin (gentle), the right-hand bend, and the bottom bend
## into the wavy straight.
static func loop_a_corners() -> Array[CornerSpec]:
	return [
		CornerSpec.new(1.57, CornerSpec.Turn.RIGHT, true, 0.7),
		CornerSpec.new(12.2, CornerSpec.Turn.RIGHT, true, 1.4, true),
		CornerSpec.new(15.95, CornerSpec.Turn.RIGHT, true, 0.8),
		CornerSpec.new(23.35, CornerSpec.Turn.RIGHT, false, 0.0),
	]
