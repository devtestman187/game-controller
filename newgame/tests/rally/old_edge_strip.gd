## loop_b's edge strip as it was first made, kept to compare the quicker making with (test_race_edge_strip_same.gd):
## every disc's and quad's triangles with their normal and winding worked out one by one. An intended change of the
## strip's look is made here too.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyEdges := preload("res://scripts/rally/rally_edges.gd")
const Map := preload("res://scripts/race/race_map.gd")

const CAR_HALF_TILES := 0.43
const PIECE_TILES := 0.12
const EARTH_UP := 0.012
const SPECK_UP := 0.018
const EARTH := Color("#c49656")
const SPECK_DARK := 0.22
const SPECK_LIGHT := 0.25
const DARK_SHARE := 0.65
const SPECKS_A_PIECE := 2
const SPECK_RADIUS_UNITS := Vector2(0.06, 0.15)
const CRUMB_RADIUS_UNITS := Vector2(0.07, 0.16)
const TUFT_SHARE := 0.4
const TUFT_IN_TILES := 0.12
const TUFT_APART_TILES := 0.25
const TUFT_GREEN := Color("#79b362")
const BLADE_UNITS := Vector3(0.09, 0.0, 0.24)
const BLADE_APART_UNITS := 0.12
const BLADE_LEAN_RAD := 0.4
const CURB_OUT_TILES := 0.15
const SEED := 5


class OldMesher extends "res://scripts/models.gd".Mesher:
	func tri(p: PackedVector3Array, color: Color, n: PackedVector3Array) -> void:
		var clockwise := (p[1] - p[0]).cross(p[2] - p[0]).dot(n[0] + n[1] + n[2]) <= 0.0
		for i: int in ([0, 1, 2] if clockwise else [0, 2, 1]):
			_add(p[i], n[i], color)

	func flat(a: Vector3, b: Vector3, c: Vector3, color: Color, out: Vector3) -> void:
		var n := (b - a).cross(c - a).normalized()
		if n.dot(out) < 0.0:
			n = -n
		tri([a, b, c], color, [n, n, n])

	func quad(corners: PackedVector3Array, color: Color, out := Vector3.UP) -> void:
		flat(corners[0], corners[1], corners[2], color, out)
		flat(corners[0], corners[2], corners[3], color, out)

	func disc(center: Vector3, radius: Vector2, color: Color, segments := 12) -> void:
		for i in segments:
			var a := TAU * i / segments
			var b := TAU * (i + 1) / segments
			flat(center, center + Vector3(cos(a) * radius.x, 0, sin(a) * radius.y),
				center + Vector3(cos(b) * radius.x, 0, sin(b) * radius.y), color, Vector3.UP)


static func add(m: Models.Mesher, track: RallyTrack) -> void:
	var edges := RallyEdges.of(track) as RallyEdges
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var pieces := ceili(track.length() / PIECE_TILES)
	var step := track.length() / pieces
	var tufted: Array[Vector2] = []
	for side: float in [-1.0, 1.0]:
		for i in pieces:
			var from := i * step
			if edges.kind(side, from + step / 2.0) == RallyEdges.Kind.WALL:
				continue
			var near := side * track.road_width / 2.0
			var far_a := side * _out(track, edges, side, from)
			var far_b := side * _out(track, edges, side, from + step)
			m.quad([Map.on_road(track, from, near, EARTH_UP), Map.on_road(track, from + step, near, EARTH_UP),
				Map.on_road(track, from + step, far_b, EARTH_UP), Map.on_road(track, from, far_a, EARTH_UP)], EARTH)
			_crumb(m, rng, Map.on_road(track, from, far_a, EARTH_UP))
			_specks(m, rng, track, Vector3(from, near, far_a))
			if rng.randf() < TUFT_SHARE:
				_tuft(m, rng, track, Vector2(from, far_a - side * rng.randf() * TUFT_IN_TILES), tufted)


static func _out(track: RallyTrack, edges: RallyEdges, side: float, progress: float) -> float:
	return track.road_width / 2.0 + edges.depth(side, progress) + CAR_HALF_TILES


static func _crumb(m: Models.Mesher, rng: RandomNumberGenerator, at: Vector3) -> void:
	m.disc(at, Vector2.ONE * rng.randf_range(CRUMB_RADIUS_UNITS.x, CRUMB_RADIUS_UNITS.y), EARTH, 7)


static func _specks(m: Models.Mesher, rng: RandomNumberGenerator, track: RallyTrack, place: Vector3) -> void:
	var side := signf(place.z)
	var inner := absf(place.y) + CURB_OUT_TILES + SPECK_RADIUS_UNITS.y / Map.UNITS_PER_TILE
	var outer := absf(place.z) - SPECK_RADIUS_UNITS.y / Map.UNITS_PER_TILE
	for k in SPECKS_A_PIECE:
		var at := Map.on_road(track, place.x + rng.randf() * PIECE_TILES, side * rng.randf_range(inner, outer), SPECK_UP)
		var shade := EARTH.darkened(SPECK_DARK) if rng.randf() < DARK_SHARE else EARTH.lightened(SPECK_LIGHT)
		m.disc(at, Vector2.ONE * rng.randf_range(SPECK_RADIUS_UNITS.x, SPECK_RADIUS_UNITS.y), shade, 7)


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
