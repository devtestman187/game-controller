## What stands still in the race: ground, road with curbs and start line, pads, ramps, and a toy town off the road.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Town := preload("res://scripts/speed_town.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const Map := preload("res://scripts/race/race_map.gd")
const Ramps := preload("res://scripts/race/race_ramps.gd")
const LoopBTown := preload("res://scripts/race/race_town_loop_b.gd")

## Road pieces short enough that the tightest bend looks round.
const PIECE_TILES := 0.25
## The red and white curb, outside the road on both sides; the big screen's framing keeps it in view.
const CURB_TILES := 0.15
## Grid of places for the town, over the board and a rim around it; far enough apart that houses don't touch.
const LOT_TILES := 1.7
## How far the lots reach past each edge of the board.
const LOTS_RIM_TILES := 2.5
const LOT_JITTER_TILES := 0.3
## A tree or bush keeps this far from the road's middle, a house (which is wider) farther.
const PLANT_CLEAR_TILES := 1.9
const HOUSE_CLEAR_TILES := 2.2
## The same town every race.
const TOWN_SEED := 14

## Times a town was built.
static var builds := 0
## Each track object's town, built once: its nodes packed, so that every race after wears the same meshes.
static var _kept: Dictionary[RallyTrack, PackedScene] = {}
static var _kept_spots: Dictionary[RallyTrack, Array] = {}

## Where the things of the town stand, in tiles.
var spots: Array[Vector2] = []

var _kit: Kit
var _track: RallyTrack


func _init(kit: Kit, track: RallyTrack) -> void:
	_kit = kit
	_track = track


## Drops the kept towns, so that a test sees what gets built from then on.
static func forget() -> void:
	_kept.clear()
	_kept_spots.clear()
	builds = 0


static func kept() -> int:
	return _kept.size()


## Adds the standing meshes, wearing this kit's material, to the parent and returns the ramps' mesh.
func build(parent: Node) -> MeshInstance3D:
	keep()
	spots.assign(_kept_spots[_track])
	var town := _kept[_track].instantiate()
	var ramps: MeshInstance3D
	for node in town.get_children():
		town.remove_child(node)
		node.owner = null
		parent.add_child(node)
		_wear(node)
		if node.name == &"Ramps":
			ramps = node as MeshInstance3D
	town.free()
	return ramps


## Builds this track's town unless it is kept already.
func keep() -> void:
	if _kept.has(_track):
		return
	builds += 1
	var town := Node3D.new()
	_make(town)
	for node in town.get_children():
		node.owner = town
	var packed := PackedScene.new()
	packed.pack(town)
	town.free()
	_kept[_track] = packed
	_kept_spots[_track] = spots.duplicate()


func _wear(node: Node) -> void:
	var many := node as MultiMeshInstance3D
	var mesh: Mesh = many.multimesh.mesh if many != null else (node as MeshInstance3D).mesh
	mesh.surface_set_material(0, _kit.material)


func _make(parent: Node) -> void:
	var m := Models.Mesher.new()
	Town.ground(m)
	_road(m)
	_start_line(m)
	_pads(m)
	# loop_b's town is planned place by place; other loops get the random lots.
	if _track.id == "loop_b":
		spots = LoopBTown.build(_kit, m, _track, parent)
	else:
		_town(m, parent)
	_kit.instance(m.mesh(_kit.material), "Standing", false, parent)
	_kit.instance(Ramps.new(_track).mesh(_kit.material), "Ramps", false, parent)


func _road(m: Models.Mesher) -> void:
	var half := _track.road_width / 2.0
	var pieces := ceili(_track.length() / PIECE_TILES)
	var step := _track.length() / pieces
	var red := Color("#d63031")
	for i in pieces:
		var span := Vector2(i * step, (i + 1) * step)
		Map.strip(m, _track, span, Vector3(-half, half, 0.04), Kit.ROAD)
		var curb := red if i % 4 < 2 else Kit.WHITE
		Map.strip(m, _track, span, Vector3(-half - CURB_TILES, -half, 0.05), curb)
		Map.strip(m, _track, span, Vector3(half, half + CURB_TILES, 0.05), curb)
		if i % 6 < 3:
			Map.strip(m, _track, span, Vector3(-0.035, 0.035, 0.06), Kit.WHITE)


func _start_line(m: Models.Mesher) -> void:
	var square := _track.road_width / 8.0
	for row in 2:
		for i in 8:
			var left := -_track.road_width / 2.0 + i * square
			Map.strip(m, _track, Vector2((row - 1) * square, row * square), Vector3(left, left + square, 0.09),
				Kit.INK if (i + row) % 2 == 0 else Kit.WHITE)


# A pad is as big as the rules' reach for it, with two arrows pointing on.
func _pads(m: Models.Mesher) -> void:
	var reach := Rules.ITEM_PICKUP_RADIUS_TILES
	for item: ItemSpec in _track.items:
		if item.kind != ItemSpec.Kind.PAD:
			continue
		Map.strip(m, _track, Vector2(item.progress - reach, item.progress + reach),
			Vector3(item.lateral - reach, item.lateral + reach, 0.07), Color("#f08a24"))
		for k in 2:
			var from := item.progress - reach + 0.08 + k * 0.36
			for wing: float in [-0.3, 0.3]:
				m.quad([Map.on_road(_track, from + 0.28, item.lateral, 0.1),
					Map.on_road(_track, from + 0.1, item.lateral + wing, 0.1),
					Map.on_road(_track, from, item.lateral + wing, 0.1),
					Map.on_road(_track, from + 0.16, item.lateral, 0.1)], Kit.WHITE)


func _town(m: Models.Mesher, parent: Node) -> void:
	var trees: Array[Transform3D] = []
	var bushes: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = TOWN_SEED
	var columns := _lots_along(_track.board_tiles.x)
	for row in _lots_along(_track.board_tiles.y):
		for column in columns:
			var spot := Vector2(column, row) * LOT_TILES - Vector2.ONE * LOTS_RIM_TILES
			spot += Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * LOT_JITTER_TILES
			var pick := rng.randf()
			var clear := _track.distance_to_centerline(spot.x, spot.y)
			if clear < PLANT_CLEAR_TILES:
				continue
			spots.append(spot)
			var at := Map.to_world(_track, spot.x, spot.y)
			if pick < 0.3 and clear >= HOUSE_CLEAR_TILES:
				Town.house(m, at, Kit.COLORS[spots.size() % Kit.COLORS.size()], 2.6 + 0.3 * (spots.size() % 3))
			elif pick < 0.7:
				trees.append(Transform3D(Basis.IDENTITY, at))
			else:
				bushes.append(Transform3D(Basis.IDENTITY, at))
	_kit.multi(Town.tree_mesh(_kit), "Trees", trees, false, parent)
	_kit.multi(Town.bush_mesh(_kit), "Bushes", bushes, false, parent)


# Places along one side of the board and its rim.
func _lots_along(board_side_tiles: int) -> int:
	return int((board_side_tiles + 2.0 * LOTS_RIM_TILES) / LOT_TILES) + 1
