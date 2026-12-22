## loop_b's town, place by place, as the approved picture has it: a row of houses round the outside facing the race, a
## hedge between them and the curb with a gap at the bottom and one at the upper right, woods behind, tree groups at the
## inner bends, and open lawn under the ranking and round the whale's place. Places are in the look sketch's tiles, as
## rally_track_loop_b.gd writes its own.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Town := preload("res://scripts/speed_town.gd")
const Models := preload("res://scripts/models.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const LoopB := preload("res://scripts/rally/rally_track_loop_b.gd")
const Map := preload("res://scripts/race/race_map.gd")

## x, y and the turn about the upright in degrees, so that the door looks at the race. In order along the outside, from
## the two at the upper right round to them again; the roof colors go round in this order.
const HOUSES: Array[Vector3] = [
	Vector3(16.38, 2.89, -50), Vector3(16.66, 4.17, -65),
	Vector3(-1.76, 5.20, 68), Vector3(-1.76, 3.90, 68), Vector3(-1.76, 2.60, 68), Vector3(-1.69, 1.21, 59),
	Vector3(-1.25, 0.04, 45), Vector3(-0.44, -0.91, 30), Vector3(0.72, -1.57, 14), Vector3(1.95, -1.76, 1),
	Vector3(3.28, -1.76, 0), Vector3(4.58, -1.76, 0), Vector3(5.88, -1.76, 0), Vector3(7.17, -1.75, -3),
	Vector3(8.43, -1.40, -20), Vector3(9.45, -0.64, -34), Vector3(10.37, 0.28, -34), Vector3(11.48, 0.64, 0),
	Vector3(12.78, 0.64, 0),
]
## Indices in Kit.COLORS: red, yellow, pink and green, none of them a player's car color.
const ROOFS: Array[int] = [6, 5, 4, 7]
const HOUSE_WIDTH_UNITS := 2.8
## The game's house is drawn this much smaller, so that a row fits between the hedge and the screen's edge.
const HOUSE_SCALE := 0.64
## The woods behind the houses, from the row nearest the road to the farthest; farther trees are drawn larger.
const WOODS_NEAR: Array[Vector2] = [
	Vector2(12.13, -0.22), Vector2(17.52, 4.38), Vector2(16.58, 9.26), Vector2(-1.75, 9.16), Vector2(-2.62, 5.75),
	Vector2(-2.60, 1.51), Vector2(-1.26, -1.33), Vector2(1.50, -2.60), Vector2(6.73, -2.62), Vector2(9.67, -1.61),
]
const WOODS_MIDDLE: Array[Vector2] = [
	Vector2(8.63, -3.15), Vector2(9.58, -2.69), Vector2(10.46, -2.01), Vector2(11.21, -1.27), Vector2(12.90, -1.05),
	Vector2(14.06, -0.94), Vector2(-3.45, 1.77), Vector2(-3.29, 0.61), Vector2(-2.91, -0.45), Vector2(-2.31, -1.40),
	Vector2(-1.53, -2.21), Vector2(-0.59, -2.83), Vector2(0.32, -3.21),
]
const WOODS_FAR: Array[Vector2] = [
	Vector2(-3.87, -0.37), Vector2(-3.35, -1.39), Vector2(-2.55, -2.42), Vector2(-1.68, -3.16),
	Vector2(10.75, -2.90), Vector2(11.53, -2.15), Vector2(13.21, -1.89), Vector2(-3.97, -2.00),
	Vector2(-3.16, -3.01), Vector2(11.97, -2.92), Vector2(13.51, -2.73),
]
## Where the sides are too near the screen's edge for a house, a small tree stands in the row.
const EDGE_TREES: Array[Vector2] = [
	Vector2(16.44, 5.45), Vector2(16.43, 6.79), Vector2(16.09, 8.08), Vector2(-1.33, 7.72), Vector2(-1.54, 6.48),
]
## The narrow lawn between the two middle stretches of road.
const NOTCH_TREES: Array[Vector2] = [
	Vector2(5.5, 5.40), Vector2(5.5, 6.48), Vector2(5.5, 7.56), Vector2(5.5, 8.64), Vector2(5.5, 9.72),
]
## The inner bends' groups: a larger tree at x, y and two smaller ones, one z tiles beside it and one w tiles before or
## behind it. The two lower groups by the whale are narrower, to leave its pool free.
const GROUPS: Array[Vector4] = [
	Vector4(1.75, 1.75, 0.62, 0.6), Vector4(1.77, 6.75, 0.62, -0.6), Vector4(8.75, 4.05, 0.62, 0.6),
	Vector4(8.70, 6.75, 0.4, -0.6), Vector4(13.25, 4.05, -0.62, 0.6), Vector4(13.35, 6.75, -0.45, -0.6),
]
## Low bushes close the bottom, where a tree or house would stand before the race.
const BUSHES: Array[Vector2] = [
	Vector2(0.9, 9.92), Vector2(2.2, 9.92), Vector2(3.5, 9.92), Vector2(7.6, 9.92), Vector2(8.9, 9.92),
	Vector2(10.2, 9.92), Vector2(11.5, 9.92), Vector2(12.8, 9.92), Vector2(14.1, 9.92),
]
const NEAR_SCALE := 0.72
const MIDDLE_SCALE := 0.82
const FAR_SCALE := 0.86
const EDGE_SCALE := 0.56
const NOTCH_SCALE := 0.6
const GROUP_SCALE := 0.68
const GROUP_SMALL_SCALE := 0.54
## Each smaller tree of a group is a little off the straight line from the larger one, in tiles.
const GROUP_SKEW_TILES := 0.08
const BUSH_SCALE := 0.5
## The hedge's runs, clockwise: each from one spot of the road's middle to another. Between them are the two gaps.
const HEDGE_RUNS: Array[Vector4] = [
	Vector4(3.09, 8.08, 13.33, 2.43), Vector4(14.40, 3.02, 7.90, 8.08),
]
## The hedge stands this far left of the road's middle, which is outside the loop: past the curb, before the doors.
const HEDGE_OUT_TILES := 1.29
const HEDGE_PIECE_TILES := 0.28


## Adds the hedge to the standing mesh and the repeated things to the parent; returns where they stand, in board tiles.
static func build(kit: Kit, m: Models.Mesher, track: RallyTrack, parent: Node) -> Array[Vector2]:
	hedge(m, track)
	var spots: Array[Vector2] = []
	var all := places(track)
	for node_name: String in all:
		var here: Array[Transform3D] = []
		here.assign(all[node_name])
		for at in here:
			spots.append(Vector2(at.origin.x, at.origin.z) / Map.UNITS_PER_TILE + Vector2(track.board_tiles) * 0.5)
		kit.multi(_mesh(kit, node_name), node_name, here, false, parent)
	return spots


## Where each repeated thing stands in the world, turned and sized: lists of Transform3D by the name of their node.
static func places(track: RallyTrack) -> Dictionary[String, Array]:
	var out: Dictionary[String, Array] = {}
	for color in ROOFS.size():
		var houses: Array[Transform3D] = []
		for i in range(color, HOUSES.size(), ROOFS.size()):
			var house := HOUSES[i]
			houses.append(_standing(track, Vector2(house.x, house.y), HOUSE_SCALE, deg_to_rad(house.z)))
		out["Houses%d" % color] = houses
	out["Trees"] = _trees(track)
	var bushes: Array[Transform3D] = []
	for place in BUSHES:
		bushes.append(_standing(track, place, BUSH_SCALE))
	out["Bushes"] = bushes
	return out


static func _trees(track: RallyTrack) -> Array[Transform3D]:
	var trees: Array[Transform3D] = []
	for row: Array in [[WOODS_NEAR, NEAR_SCALE], [WOODS_MIDDLE, MIDDLE_SCALE], [WOODS_FAR, FAR_SCALE],
			[EDGE_TREES, EDGE_SCALE], [NOTCH_TREES, NOTCH_SCALE]]:
		var line: Array[Vector2] = row[0]
		var size: float = row[1]
		for place in line:
			trees.append(_standing(track, place, size))
	for group in GROUPS:
		var at := Vector2(group.x, group.y)
		trees.append(_standing(track, at, GROUP_SCALE))
		var beside := Vector2(group.z, GROUP_SKEW_TILES * 0.5 * signf(group.w))
		trees.append(_standing(track, at + beside, GROUP_SMALL_SCALE))
		var before := Vector2(GROUP_SKEW_TILES * signf(group.z), group.w)
		trees.append(_standing(track, at + before, GROUP_SMALL_SCALE))
	return trees


static func _standing(track: RallyTrack, place: Vector2, size: float, turn := 0.0) -> Transform3D:
	var tile := place + LoopB.SHIFT
	return Transform3D(Basis(Vector3.UP, turn).scaled_local(Vector3.ONE * size), Map.to_world(track, tile.x, tile.y))


# The houses' mesh has its node's roof color; trees and bushes are the game's own.
static func _mesh(kit: Kit, node_name: String) -> ArrayMesh:
	if node_name == "Trees":
		return Town.tree_mesh(kit)
	if node_name == "Bushes":
		return Town.bush_mesh(kit)
	var m := Models.Mesher.new()
	Town.house(m, Vector3.ZERO, Kit.COLORS[ROOFS[node_name.to_int()]], HOUSE_WIDTH_UNITS)
	return m.mesh(kit.material)


## The hedge's short pieces with their shade, along its runs.
static func hedge(m: Models.Mesher, track: RallyTrack) -> void:
	for run in HEDGE_RUNS:
		var from := _progress(track, Vector2(run.x, run.y))
		var length := fposmod(_progress(track, Vector2(run.z, run.w)) - from, track.length())
		var pieces := ceili(length / HEDGE_PIECE_TILES)
		for i in pieces:
			_piece(m, Map.on_road(track, from + length * i / pieces, -HEDGE_OUT_TILES, 0.0),
				Map.on_road(track, from + length * (i + 1) / pieces, -HEDGE_OUT_TILES, 0.0))


static func _progress(track: RallyTrack, spot: Vector2) -> float:
	var tile := spot + LoopB.SHIFT
	return track.nearest_progress(tile.x, tile.y)


# A clipped box of leaves with a lighter top, and its shade to the lower right.
static func _piece(m: Models.Mesher, a: Vector3, b: Vector3) -> void:
	var along := b - a
	var turn := Basis(Vector3.UP, atan2(-along.z, along.x))
	var middle := (a + b) * 0.5
	var length := along.length()
	m.box(middle + Vector3(0.14, 0.03, 0.2), Vector3(length + 0.1, 0.02, 0.55), Kit.GRASS.darkened(0.2), turn)
	m.box(middle + Vector3(0, 0.16, 0), Vector3(length + 0.12, 0.3, 0.36), Kit.LEAVES.darkened(0.08), turn)
	m.box(middle + Vector3(0, 0.33, 0), Vector3(length + 0.12, 0.05, 0.26), Kit.LEAVES.lightened(0.12), turn)
