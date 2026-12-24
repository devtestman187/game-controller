## Measures loop_b's edges from the track and the rules: the source of the numbers rally_edges_loop_b.gd stores. Too
## slow for the game's own path (a TV stood still while it searched). After a change of the track or of an edge rule,
## run tests/make_rally_edges.gd.
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const LoopB := preload("res://scripts/rally/rally_track_loop_b.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const RallyEdges := preload("res://scripts/rally/rally_edges.gd")

## Distance between the measured places along the road.
const SAMPLE_TILES := 0.25
## The step of the search for another road beside this one.
const FREE_STEP_TILES := 0.05
## Half the window over which the road's bend is measured.
const BEND_HALF_TILES := 0.35


class Measured:
	## The outer side's grass: from this progress onwards, for this long.
	var open_from := 0.0
	var open_tiles := 0.0
	## Depths at the samples, the outer side and the inner one.
	var outer := PackedFloat64Array()
	var inner := PackedFloat64Array()


static func measure(track: RallyTrack) -> Measured:
	var out := Measured.new()
	var length := track.length()
	# The grass of the outer side lies from the hedge's end to its start.
	var run := LoopB.HEDGE_RUN
	out.open_from = _progress(track, Vector2(run.z, run.w))
	out.open_tiles = fposmod(_progress(track, Vector2(run.x, run.y)) - out.open_from, length)
	var samples := ceili(length / SAMPLE_TILES)
	var shallow := _progress(track, LoopB.SHALLOW_BEND)
	var pool := _progress(track, LoopB.BESIDE_POOL)
	for i in samples:
		var progress := length * i / samples
		# The bend turns left, so its inside is the outer side; the pool lies on the inner one.
		out.outer.append(minf(_sample(track, -1.0, progress), _cap(progress - shallow, length,
			Rules.EDGE_SHALLOW_HALF_TILES, Rules.EDGE_SHALLOW_DEPTH_TILES)))
		out.inner.append(minf(_sample(track, 1.0, progress), _cap(progress - pool, length,
			Rules.EDGE_POOL_HALF_TILES, Rules.EDGE_POOL_DEPTH_TILES)))
	return out


# The deepest the grass may be this far along the road from a capped place's middle: `deep` over `half_tiles` of road
# to each side, then easing out to the full depth.
static func _cap(away_tiles: float, length: float, half_tiles: float, deep: float) -> float:
	var off := absf(fposmod(away_tiles + length / 2.0, length) - length / 2.0)
	var out := clampf((off - half_tiles) / Rules.EDGE_SHALLOW_RAMP_TILES, 0.0, 1.0)
	return lerpf(deep, Rules.EDGE_GRASS_DEPTH_TILES, out)


static func _progress(track: RallyTrack, spot: Vector2) -> float:
	var tile := spot + LoopB.SHIFT
	return track.nearest_progress(tile.x, tile.y)


# The depth here before any taper; a wall's places have one too, for reading between samples.
static func _sample(track: RallyTrack, side: float, progress: float) -> float:
	var before := track.tangent_at(progress - BEND_HALF_TILES)
	var after := track.tangent_at(progress + BEND_HALF_TILES)
	# Positive for a right turn (clockwise on screen), whose inside is the right.
	var bend := Vector2(before.x, before.y).angle_to(Vector2(after.x, after.y)) / (2.0 * BEND_HALF_TILES)
	return RallyEdges.depth_for(_free(track, side, progress), bend * side / Rules.EDGE_INNER_TURN_RAD_PER_TILE, INF)


# The ground from this road's edge straight out to the next road's, searched as far as the full depth needs.
static func _free(track: RallyTrack, side: float, progress: float) -> float:
	var half := track.road_width / 2.0
	var enough := Rules.EDGE_GRASS_DEPTH_TILES / Rules.EDGE_GRASS_FREE_SHARE
	var free := 0.0
	while free < enough:
		var at := track.point_beside(progress, side * (half + free + FREE_STEP_TILES))
		if track.distance_to_centerline(at.x, at.y) <= half:
			break
		free += FREE_STEP_TILES
	return free
