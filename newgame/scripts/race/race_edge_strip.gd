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
## The road between two of the ground's places, each with a crumb on the edge and a speck.
const PIECE_TILES := 0.12
## The earth's band spans several places where it can: its straight sides stay this near the rule's outer edge (the
## drawn edge may miss by 0.03) and, under the curb, this near the road's edge.
const EDGE_OFF_TILES := 0.02
const NEAR_OFF_TILES := 0.05
## The most places one piece of the band spans.
const BAND_MOST_PIECES := 12
## Heights in units: above the lawn, under the shade of trees and bushes, the road (0.04) and the curb.
const EARTH_UP := 0.012
const SPECK_UP := 0.018
const EARTH := Color("#c49656")
const SPECK_DARK := 0.22
const SPECK_LIGHT := 0.25
## Of the specks, this many are darker than the earth; the others are lighter.
const DARK_SHARE := 0.65
## Specks and crumbs have 4 corners, 2 triangles each. A place's speck covers what two 7-cornered ones with radii
## from this range covered: its radius is their squares' sum's root, times sqrt(3.5 * sin(TAU / 7) / 2) for the corners.
const SPECK_RADIUS_UNITS := Vector2(0.06, 0.15)
const SPECK_GROWTH := 1.17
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


static func add(m: Models.Mesher, track: RallyTrack) -> void:
	var edges := RallyEdges.of(track) as RallyEdges
	if edges == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var pieces := ceili(track.length() / PIECE_TILES)
	var step := track.length() / pieces
	var tufted: Array[Vector2] = []
	for side: float in [-1.0, 1.0]:
		var run_from := -1
		for i in pieces:
			var from := i * step
			if edges.kind(side, from + step / 2.0) == RallyEdges.Kind.WALL:
				if run_from >= 0:
					_band(m, track, edges, side, Vector2i(run_from, i))
				run_from = -1
				continue
			run_from = i if run_from < 0 else run_from
			var far := side * _out(track, edges, side, from)
			_crumb(m, rng, Map.on_road(track, from, far, EARTH_UP))
			_speck(m, rng, track, Vector2(from, far))
			if rng.randf() < TUFT_SHARE:
				_tuft(m, rng, track, Vector2(from, far - side * rng.randf() * TUFT_IN_TILES), tufted)
		if run_from >= 0:
			_band(m, track, edges, side, Vector2i(run_from, pieces))


# The strip's outer edge, in tiles from the road's middle.
static func _out(track: RallyTrack, edges: RallyEdges, side: float, progress: float) -> float:
	return track.road_width / 2.0 + edges.depth(side, progress) + CAR_HALF_TILES


# The earth over a run of grass, from place run.x to place run.y: long pieces on the straight and in gentle bends,
# short ones in the tapers and tight bends.
static func _band(m: Models.Mesher, track: RallyTrack, edges: RallyEdges, side: float, run: Vector2i) -> void:
	var step := track.length() / ceili(track.length() / PIECE_TILES)
	var first := run.x
	while first < run.y:
		var last := first + 1
		while last < run.y and last - first < BAND_MOST_PIECES \
				and _fits(track, edges, side, Vector2(first, last + 1) * step):
			last += 1
		var span := Vector2(first, last) * step
		var near := side * track.road_width / 2.0
		m.quad([Map.on_road(track, span.x, near, EARTH_UP), Map.on_road(track, span.y, near, EARTH_UP),
			Map.on_road(track, span.y, side * _out(track, edges, side, span.y), EARTH_UP),
			Map.on_road(track, span.x, side * _out(track, edges, side, span.x), EARTH_UP)], EARTH)
		first = last


# Whether one piece over span (two progresses) stays near enough to both edges, looked at every half place.
static func _fits(track: RallyTrack, edges: RallyEdges, side: float, span: Vector2) -> bool:
	var near := side * track.road_width / 2.0
	var near_a := Map.on_road(track, span.x, near, EARTH_UP)
	var near_b := Map.on_road(track, span.y, near, EARTH_UP)
	var far_a := Map.on_road(track, span.x, side * _out(track, edges, side, span.x), EARTH_UP)
	var far_b := Map.on_road(track, span.y, side * _out(track, edges, side, span.y), EARTH_UP)
	var looks := ceili((span.y - span.x) / PIECE_TILES * 2.0)
	for k in range(1, looks):
		var at := lerpf(span.x, span.y, float(k) / looks)
		var far := Map.on_road(track, at, side * _out(track, edges, side, at), EARTH_UP)
		if _off(far, far_a, far_b) > EDGE_OFF_TILES \
				or _off(Map.on_road(track, at, near, EARTH_UP), near_a, near_b) > NEAR_OFF_TILES:
			return false
	return true


# How far a place is from the straight line from a to b, in tiles.
static func _off(place: Vector3, a: Vector3, b: Vector3) -> float:
	return place.distance_to(Geometry3D.get_closest_point_to_segment(place, a, b)) / Map.UNITS_PER_TILE


static func _crumb(m: Models.Mesher, rng: RandomNumberGenerator, at: Vector3) -> void:
	var radius := rng.randf_range(CRUMB_RADIUS_UNITS.x, CRUMB_RADIUS_UNITS.y)
	_chip(m, at, radius, radius / CRUMB_RADIUS_UNITS.y * TAU * 4.0, EARTH)


# A pebble or blotch between the curb and the edge. place is (progress, the strip's edge).
static func _speck(m: Models.Mesher, rng: RandomNumberGenerator, track: RallyTrack, place: Vector2) -> void:
	var drawn := _draw_speck(rng)
	var radius := Vector2(drawn.w, _draw_speck(rng).w).length() * SPECK_GROWTH
	var inner := track.road_width / 2.0 + CURB_OUT_TILES + radius / Map.UNITS_PER_TILE
	var outer := absf(place.y) - radius / Map.UNITS_PER_TILE
	var at := Map.on_road(track, place.x + drawn.x * PIECE_TILES, signf(place.y) * lerpf(inner, outer, drawn.y),
		SPECK_UP)
	var shade := EARTH.darkened(SPECK_DARK) if drawn.z < DARK_SHARE else EARTH.lightened(SPECK_LIGHT)
	_chip(m, at, radius, drawn.x * TAU, shade)


# One speck's draws: along, across, shade and radius. A place draws two, though it shows one of their summed size, so
# that the tufts that follow stand where they did.
static func _draw_speck(rng: RandomNumberGenerator) -> Vector4:
	var along := rng.randf()
	var across := rng.randf()
	var shade := rng.randf()
	return Vector4(along, across, shade, rng.randf_range(SPECK_RADIUS_UNITS.x, SPECK_RADIUS_UNITS.y))


# A flat lump of 4 corners lying on the ground, turned by turn_rad.
static func _chip(m: Models.Mesher, at: Vector3, radius: float, turn_rad: float, color: Color) -> void:
	var corners := PackedVector3Array()
	for k in 4:
		var angle := turn_rad + k * PI / 2.0
		corners.append(at + Vector3(cos(angle), 0.0, sin(angle)) * radius)
	m.quad(corners, color)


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
