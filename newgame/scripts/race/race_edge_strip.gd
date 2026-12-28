## The worn earth beside loop_b's road, where a car may go: it reaches as far as the outer wheels of a car at the rule's
## full depth (rally_edges.gd), so what looks soft is soft. It lies under the road and curb, which cover its inner part
## and whatever reaches onto another stretch of road. Built once, into the town's standing mesh.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyEdges := preload("res://scripts/rally/rally_edges.gd")
const Map := preload("res://scripts/race/race_map.gd")

## Half the drawn car's width: the wheels' outer face, (0.97 + 0.45 / 2) units at the race's 1.15, over 3.2 a tile.
const CAR_HALF_TILES := 0.43
## Road pieces of the strip, short enough that the tapers and bends look smooth.
const PIECE_TILES := 0.12
## Heights in units: above the lawn, under the shade of trees and bushes, the road (0.04) and the curb.
const EARTH_UP := 0.012
const SPECK_UP := 0.018
const EARTH := Color("#c49656")
const SPECK_DARK := 0.22
const SPECK_LIGHT := 0.25
## Of the specks, this many are darker than the earth; the others are lighter.
const DARK_SHARE := 0.65
const SPECKS_A_PIECE := 2
const SPECK_RADIUS_UNITS := Vector2(0.06, 0.15)
## Clumps of earth over the outer edge, so that it is ragged: by at most their radius, 0.05 tiles.
const CRUMB_RADIUS_UNITS := Vector2(0.07, 0.16)
## Grass coming through along the outer edge, on this share of the pieces.
const TUFT_SHARE := 0.4
const TUFT_IN_TILES := 0.12
const TUFT_APART_TILES := 0.25
const TUFT_GREEN := Color("#79b362")
const BLADE_UNITS := Vector3(0.09, 0.0, 0.24)
const BLADE_APART_UNITS := 0.12
const BLADE_LEAN_RAD := 0.4
## Tufts stand no nearer the road's middle than the curb's outer edge.
const CURB_OUT_TILES := 0.15
## The same ground every race.
const SEED := 5


var _m: Models.Mesher
var _track: RallyTrack
var _edges: RallyEdges
## One sequence through both sides, so the pieces are called in their order.
var _rng := RandomNumberGenerator.new()
var _tufted: Array[Vector2] = []


func _init(m: Models.Mesher, track: RallyTrack, edges: RallyEdges) -> void:
	_m = m
	_track = track
	_edges = edges
	_rng.seed = SEED


static func add(m: Models.Mesher, track: RallyTrack) -> void:
	for piece in pieces_of(m, track):
		piece.call()


## The same strip in pieces to be called in turn, each with at most `most` road pieces' worth of earth (each side whole
## without it); none for a track without edges.
static func pieces_of(m: Models.Mesher, track: RallyTrack, most := 1 << 30) -> Array[Callable]:
	var out: Array[Callable] = []
	var edges := RallyEdges.of(track) as RallyEdges
	if edges == null:
		return out
	var strip := new(m, track, edges)
	var count := ceili(track.length() / PIECE_TILES)
	var step := track.length() / count
	for side: float in [-1.0, 1.0]:
		# A side is cut where it has earth, not by length: walls have none and would leave some pieces with little.
		var earthy := PackedInt32Array()
		for i in count:
			if edges.kind(side, i * step + step / 2.0) != RallyEdges.Kind.WALL:
				earthy.append(i)
		var parts := maxi(1, ceili(float(earthy.size()) / most))
		var from := 0
		for part in parts:
			var to := count if part == parts - 1 else earthy[earthy.size() * (part + 1) / parts]
			var span := Vector2i(from, to)
			out.append(func() -> void: strip._run(side, span, count))
			from = to
	return out


# The road pieces from span.x to before span.y of `count`, on one side.
func _run(side: float, span: Vector2i, count: int) -> void:
	var step := _track.length() / count
	# Where the last piece ended, and its two corners there: the next one mostly starts at the very same progress,
	# and asking the road for a place is the dear part.
	var end := NAN
	var end_near := Vector3.ZERO
	var end_far := Vector3.ZERO
	for i in range(span.x, span.y):
		var from := i * step
		if _edges.kind(side, from + step / 2.0) == RallyEdges.Kind.WALL:
			continue
		var near := side * _track.road_width / 2.0
		var far_a := side * _out(_track, _edges, side, from)
		var far_b := side * _out(_track, _edges, side, from + step)
		var near_from := end_near if from == end else Map.on_road(_track, from, near, EARTH_UP)
		var far_from := end_far if from == end else Map.on_road(_track, from, far_a, EARTH_UP)
		end = from + step
		end_near = Map.on_road(_track, end, near, EARTH_UP)
		end_far = Map.on_road(_track, end, far_b, EARTH_UP)
		_m.quad([near_from, end_near, end_far, far_from], EARTH)
		_crumb(_m, _rng, far_from)
		_specks(_m, _rng, _track, Vector3(from, near, far_a))
		if _rng.randf() < TUFT_SHARE:
			_tuft(_m, _rng, _track, Vector2(from, far_a - side * _rng.randf() * TUFT_IN_TILES), _tufted)


# The strip's outer edge, in tiles from the road's middle.
static func _out(track: RallyTrack, edges: RallyEdges, side: float, progress: float) -> float:
	return track.road_width / 2.0 + edges.depth(side, progress) + CAR_HALF_TILES


static func _crumb(m: Models.Mesher, rng: RandomNumberGenerator, at: Vector3) -> void:
	m.disc(at, Vector2.ONE * rng.randf_range(CRUMB_RADIUS_UNITS.x, CRUMB_RADIUS_UNITS.y), EARTH, 7)


# Pebbles and blotches between the curb and the edge. place is (progress, the road's edge, the strip's edge).
static func _specks(m: Models.Mesher, rng: RandomNumberGenerator, track: RallyTrack, place: Vector3) -> void:
	var side := signf(place.z)
	var inner := absf(place.y) + CURB_OUT_TILES + SPECK_RADIUS_UNITS.y / Map.UNITS_PER_TILE
	var outer := absf(place.z) - SPECK_RADIUS_UNITS.y / Map.UNITS_PER_TILE
	for k in SPECKS_A_PIECE:
		var at := Map.on_road(track, place.x + rng.randf() * PIECE_TILES, side * rng.randf_range(inner, outer), SPECK_UP)
		var shade := EARTH.darkened(SPECK_DARK) if rng.randf() < DARK_SHARE else EARTH.lightened(SPECK_LIGHT)
		m.disc(at, Vector2.ONE * rng.randf_range(SPECK_RADIUS_UNITS.x, SPECK_RADIUS_UNITS.y), shade, 7)


# Three blades at place (progress, lateral); none where the edge runs over another stretch of road, nor by another
# tuft: inside a tight bend the edge's places crowd together.
static func _tuft(m: Models.Mesher, rng: RandomNumberGenerator, track: RallyTrack, place: Vector2,
		tufted: Array[Vector2]) -> void:
	var spot := track.point_beside(place.x, place.y)
	if track.distance_to_centerline(spot.x, spot.y) < track.road_width / 2.0 + CURB_OUT_TILES:
		return
	var here := Vector2(spot.x, spot.y)
	for other in tufted:
		if here.distance_to(other) < TUFT_APART_TILES:
			return
	tufted.append(here)
	var at := Map.to_world(track, spot.x, spot.y, BLADE_UNITS.z / 2.0)
	for k: int in [-1, 0, 1]:
		var shift := Vector3(k * BLADE_APART_UNITS, 0.0, rng.randf_range(-0.5, 0.5) * BLADE_APART_UNITS)
		m.cylinder(at + shift, BLADE_UNITS, TUFT_GREEN, 4, Basis(Vector3.BACK, -k * BLADE_LEAN_RAD))
