## What stands still in the race: ground, road with curbs and start line, pads, ramps, and a toy town off the road.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Town := preload("res://scripts/speed_town.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const RampSpec := preload("res://scripts/rally/rally_ramp.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const Map := preload("res://scripts/race/race_map.gd")

## A ramp is as long as the speed scene's (3 units), and as high.
const RAMP_TILES := 3.0 / Map.UNITS_PER_TILE
const RAMP_HEIGHT := 0.8
## Road pieces short enough that the tightest bend looks round.
const PIECE_TILES := 0.25
const RAMP_PIECES := 4
## Grid of places for the town, over the board and a rim around it; far enough apart that houses don't touch.
const LOT_TILES := 1.7
const LOTS_FROM_TILES := -2.5
const LOTS_TO_TILES := 16.5
const LOT_JITTER_TILES := 0.3
## A tree or bush keeps this far from the road's middle, a house (which is wider) farther.
const PLANT_CLEAR_TILES := 1.9
const HOUSE_CLEAR_TILES := 2.2
## The same town every race.
const TOWN_SEED := 14

## Where the things of the town stand, in tiles.
var spots: Array[Vector2] = []

var _kit: Kit
var _track: RallyTrack


func _init(kit: Kit, track: RallyTrack) -> void:
	_kit = kit
	_track = track


## Adds the standing meshes to the parent and returns the ramps' mesh.
func build(parent: Node) -> MeshInstance3D:
	var m := Models.Mesher.new()
	Town.ground(m)
	_road(m)
	_start_line(m)
	_pads(m)
	_town(m, parent)
	_kit.instance(m.mesh(_kit.material), "Standing", false, parent)
	var ramps := Models.Mesher.new()
	for ramp: RampSpec in _track.ramps:
		_ramp(ramps, ramp)
	return _kit.instance(ramps.mesh(_kit.material), "Ramps", false, parent)


func _road(m: Models.Mesher) -> void:
	var half := _track.road_width / 2.0
	var pieces := ceili(_track.length() / PIECE_TILES)
	var step := _track.length() / pieces
	var red := Color("#d63031")
	for i in pieces:
		var span := Vector2(i * step, (i + 1) * step)
		Map.strip(m, _track, span, Vector3(-half, half, 0.04), Kit.ROAD)
		var curb := red if i % 4 < 2 else Kit.WHITE
		Map.strip(m, _track, span, Vector3(-half - 0.15, -half, 0.05), curb)
		Map.strip(m, _track, span, Vector3(half, half + 0.15, 0.05), curb)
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


func _ramp(m: Models.Mesher, ramp: RampSpec) -> void:
	var half := ramp.side * _track.road_width / 2.0
	var start := ramp.lip_progress - RAMP_TILES
	var deep := Color("#5b3f98")
	for i in RAMP_PIECES:
		var a := start + RAMP_TILES * i / RAMP_PIECES
		var b := start + RAMP_TILES * (i + 1) / RAMP_PIECES
		var low := RAMP_HEIGHT * i / RAMP_PIECES + 0.05
		var high := RAMP_HEIGHT * (i + 1) / RAMP_PIECES + (0.05 if i < RAMP_PIECES - 1 else 0.0)
		var top: Array[Vector3] = [Map.on_road(_track, a, 0.0, low), Map.on_road(_track, a, half, low),
			Map.on_road(_track, b, half, high), Map.on_road(_track, b, 0.0, high)]
		m.quad(top, Color("#8e6bd1"))
		for edge: float in [0.0, half]:
			var out := Map.on_road(_track, a, edge, 0.0) - Map.on_road(_track, a, half - edge, 0.0)
			m.quad([Map.on_road(_track, a, edge, 0.0), Map.on_road(_track, b, edge, 0.0),
				Map.on_road(_track, b, edge, high), Map.on_road(_track, a, edge, low)], deep, out)
	var tangent: RallyVec = _track.tangent_at(ramp.lip_progress)
	var ahead := Vector3(tangent.x, 0, tangent.y)
	m.quad([Map.on_road(_track, ramp.lip_progress, 0.0, RAMP_HEIGHT),
		Map.on_road(_track, ramp.lip_progress, half, RAMP_HEIGHT), Map.on_road(_track, ramp.lip_progress, half, 0.0),
		Map.on_road(_track, ramp.lip_progress, 0.0, 0.0)], deep, ahead)
	_ramp_arrows(m, start, half * 0.5)


# Two white arrows up the slope.
func _ramp_arrows(m: Models.Mesher, start: float, middle: float) -> void:
	for k in 2:
		var u := 0.2 + 0.4 * k
		for wing: float in [-0.28, 0.28]:
			m.quad([_on_slope(start, u + 0.28, middle), _on_slope(start, u + 0.08, middle + wing),
				_on_slope(start, u - 0.06, middle + wing), _on_slope(start, u + 0.14, middle)], Kit.WHITE)


# A point just above the ramp, a share u of the way up it.
func _on_slope(start: float, u: float, lateral: float) -> Vector3:
	return Map.on_road(_track, start + u * RAMP_TILES, lateral, RAMP_HEIGHT * u + 0.12)


func _town(m: Models.Mesher, parent: Node) -> void:
	var trees: Array[Transform3D] = []
	var bushes: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = TOWN_SEED
	var count := int((LOTS_TO_TILES - LOTS_FROM_TILES) / LOT_TILES) + 1
	for row in count:
		for column in count:
			var spot := Vector2(column, row) * LOT_TILES + Vector2.ONE * LOTS_FROM_TILES
			spot += Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * LOT_JITTER_TILES
			var pick := rng.randf()
			var clear := _track.distance_to_centerline(spot.x, spot.y)
			if clear < PLANT_CLEAR_TILES:
				continue
			spots.append(spot)
			var at := Map.to_world(spot.x, spot.y)
			if pick < 0.3 and clear >= HOUSE_CLEAR_TILES:
				Town.house(m, at, Kit.COLORS[spots.size() % Kit.COLORS.size()], 2.6 + 0.3 * (spots.size() % 3))
			elif pick < 0.7:
				trees.append(Transform3D(Basis.IDENTITY, at))
			else:
				bushes.append(Transform3D(Basis.IDENTITY, at))
	_kit.multi(Town.tree_mesh(_kit), "Trees", trees, false, parent)
	_kit.multi(Town.bush_mesh(_kit), "Bushes", bushes, false, parent)
