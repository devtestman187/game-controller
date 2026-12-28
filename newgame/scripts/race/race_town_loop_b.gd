## loop_b's town, place by place, as the approved picture has it: a row of houses round the outside facing the race, a
## hedge between them and the curb with a gap at the bottom, woods behind, tree groups at the inner bends, and open lawn
## under the ranking and round the whale's place. Places are in the look sketch's tiles, as rally_track_loop_b.gd writes
## its own.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Town := preload("res://scripts/speed_town.gd")
const Models := preload("res://scripts/models.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const LoopB := preload("res://scripts/rally/rally_track_loop_b.gd")
const Map := preload("res://scripts/race/race_map.gd")
const EdgeStrip := preload("res://scripts/race/race_edge_strip.gd")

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
## The town look's soft roof colors: none can be taken for a player's color.
const ROOF_BRICK := Color("#c96a5b")
const ROOF_MUSTARD := Color("#d9a441")
const ROOF_SLATE := Color("#7fa7b8")
const ROOF_LILAC := Color("#a98bb8")
const ROOFS: Array[Color] = [ROOF_BRICK, ROOF_MUSTARD, ROOF_SLATE, ROOF_LILAC]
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
	Vector2(16.70, 5.45), Vector2(16.70, 6.79), Vector2(16.38, 8.15), Vector2(-1.60, 7.80), Vector2(-1.90, 6.85),
]
## The lawn between the two middle stretches of road is too narrow for a tree clear of both sides' cars: its trees
## stand together where it opens at the bottom.
const NOTCH_TREES: Array[Vector2] = [
	Vector2(5.50, 8.80), Vector2(5.05, 9.25), Vector2(5.95, 9.25), Vector2(5.50, 9.65), Vector2(6.00, 9.80),
]
## The inner bends' groups: a larger tree each, and its two smaller ones. Every tree is clear of a car at full depth.
## Four frame the whale's pool at its corners. There is no room inside the lower left bend: its group stands outside
## it, behind the hedge, and the rabbit's sign stands where its larger tree would.
const GROUP_TREES: Array[Vector2] = [
	Vector2(2.20, 2.20), Vector2(9.50, 4.60), Vector2(9.37, 5.90), Vector2(12.64, 4.62),
	Vector2(12.74, 6.22),
]
const GROUP_SMALL_TREES: Array[Vector2] = [
	Vector2(2.62, 2.20), Vector2(2.20, 2.65), Vector2(-0.22, 9.80), Vector2(-1.15, 9.00), Vector2(9.95, 4.60),
	Vector2(9.40, 5.05), Vector2(9.38, 5.45), Vector2(9.30, 6.32), Vector2(12.80, 4.98),
]
## Low bushes close the bottom, where a tree or house would stand before the race; the last three fill out the groups
## round the pool where a tree would stand before the whale.
const BUSHES: Array[Vector2] = [
	Vector2(0.9, 10.1), Vector2(2.2, 10.1), Vector2(3.5, 10.1), Vector2(7.6, 10.1), Vector2(8.9, 10.1),
	Vector2(10.2, 10.1), Vector2(11.5, 10.1), Vector2(12.8, 10.1), Vector2(14.1, 10.1),
	Vector2(10.40, 4.55), Vector2(12.86, 5.58), Vector2(9.30, 4.68),
]
const NEAR_SCALE := 0.72
const MIDDLE_SCALE := 0.82
const FAR_SCALE := 0.86
const EDGE_SCALE := 0.56
const NOTCH_SCALE := 0.6
const GROUP_SCALE := 0.68
const GROUP_SMALL_SCALE := 0.54
const BUSH_SCALE := 0.5
## The hedge stands this far left of the road's middle, which is outside the loop: past the curb, before the doors.
const HEDGE_OUT_TILES := 1.29
const HEDGE_PIECE_TILES := 0.28


## The worn earth and the hedge, added to the standing mesh by calling these in turn.
static func ground_pieces(m: Models.Mesher, track: RallyTrack, earth_most: int,
		hedge_parts: int) -> Array[Callable]:
	var out := EdgeStrip.pieces_of(m, track, earth_most)
	for part in hedge_parts:
		out.append(func() -> void: hedge(m, track, part, hedge_parts))
	return out


## Adds the repeated things to the parent; returns where they stand, in board tiles. `made` holds their meshes by
## node name, from mesh_of().
static func build(kit: Kit, track: RallyTrack, parent: Node, made: Dictionary[String, ArrayMesh]) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var all := places(track)
	for node_name: String in all:
		var here: Array[Transform3D] = []
		here.assign(all[node_name])
		for at in here:
			spots.append(Vector2(at.origin.x, at.origin.z) / Map.UNITS_PER_TILE + Vector2(track.board_tiles) * 0.5)
		kit.multi(made[node_name], node_name, here, false, parent)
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
			[EDGE_TREES, EDGE_SCALE], [NOTCH_TREES, NOTCH_SCALE], [GROUP_TREES, GROUP_SCALE],
			[GROUP_SMALL_TREES, GROUP_SMALL_SCALE]]:
		var line: Array[Vector2] = row[0]
		var size: float = row[1]
		for place in line:
			trees.append(_standing(track, place, size))
	return trees


static func _standing(track: RallyTrack, place: Vector2, size: float, turn := 0.0) -> Transform3D:
	var tile := place + LoopB.SHIFT
	return Transform3D(Basis(Vector3.UP, turn).scaled_local(Vector3.ONE * size), Map.to_world(track, tile.x, tile.y))


# The houses' mesh has its node's roof color; trees and bushes are the game's own.
static func mesh_of(kit: Kit, node_name: String) -> ArrayMesh:
	if node_name == "Trees":
		return Town.tree_mesh(kit)
	if node_name == "Bushes":
		return Town.bush_mesh(kit)
	var m := Models.Mesher.new()
	Town.house(m, Vector3.ZERO, ROOFS[node_name.to_int()], HOUSE_WIDTH_UNITS)
	return m.mesh(kit.material)


## The hedge's short pieces with their shade, along its run: all of them, or part `part` of `parts`, counted from 0.
static func hedge(m: Models.Mesher, track: RallyTrack, part := 0, parts := 1) -> void:
	var run := LoopB.HEDGE_RUN
	var from := _progress(track, Vector2(run.x, run.y))
	var length := fposmod(_progress(track, Vector2(run.z, run.w)) - from, track.length())
	var pieces := ceili(length / HEDGE_PIECE_TILES)
	for i in range(pieces * part / parts, pieces * (part + 1) / parts):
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
