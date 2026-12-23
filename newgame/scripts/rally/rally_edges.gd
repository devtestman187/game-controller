## The rule of loop_b's edges: for a side and a progress, whether a wall or grass lies there, and how far a car's middle
## may pass the road's edge. Sides are -1 (left of the way of travel, outer) and 1 (right, inner). The hedge's run is
## a wall; the grass is everywhere else. The depths are measured once per track and read between the samples.
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const LoopB := preload("res://scripts/rally/rally_track_loop_b.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")

enum Kind { WALL, GRASS }

## Distance between the measured places along the road.
const SAMPLE_TILES := 0.25
## The step of the search for another road beside this one.
const FREE_STEP_TILES := 0.05
## Half the window over which the road's bend is measured.
const BEND_HALF_TILES := 0.35

static var _made: Dictionary[int, RefCounted] = {}

# The outer side's grass: from this progress onwards, for this long.
var _open_from := 0.0
var _open_tiles := 0.0
var _length := 0.0
# Depths at the samples, the outer side and the inner one.
var _outer := PackedFloat64Array()
var _inner := PackedFloat64Array()


## The edges of `track`, or null where it has none (loop_a keeps today's rule). The same object each time.
static func of(track: RallyTrack) -> RefCounted:
	if track.id != "loop_b":
		return null
	var key := track.get_instance_id()
	if not _made.has(key):
		var edges := new()
		edges._measure(track)
		_made[key] = edges
	return _made[key]


## The depth of grass with `free_tiles` of ground up to the next road, `inner` from 0 (straight) to 1 (inside a corner)
## and `to_wall_tiles` of road to the next wall on this side.
static func depth_for(free_tiles: float, inner: float, to_wall_tiles: float) -> float:
	var open := minf(Rules.EDGE_GRASS_DEPTH_TILES, Rules.EDGE_GRASS_FREE_SHARE * free_tiles)
	var cap := lerpf(Rules.EDGE_GRASS_DEPTH_TILES, Rules.EDGE_INNER_DEPTH_TILES, clampf(inner, 0.0, 1.0))
	return minf(open, cap) * _taper(to_wall_tiles)


static func _taper(to_wall_tiles: float) -> float:
	return clampf(to_wall_tiles / Rules.EDGE_TAPER_TILES, 0.0, 1.0)


func kind(side: float, progress: float) -> Kind:
	if side > 0.0 or fposmod(progress - _open_from, _length) < _open_tiles:
		return Kind.GRASS
	return Kind.WALL


## How far a car's middle may pass the road's edge, in tiles; 0 at a wall.
func depth(side: float, progress: float) -> float:
	if kind(side, progress) == Kind.WALL:
		return 0.0
	var table := _inner if side > 0.0 else _outer
	var at := fposmod(progress, _length) / _length * table.size()
	var i := int(at) % table.size()
	var deep := lerpf(table[i], table[(i + 1) % table.size()], at - floorf(at))
	if side > 0.0:
		return deep
	# The taper is not read between samples: a wall's end rarely lies on one.
	var along := fposmod(progress - _open_from, _length)
	return deep * _taper(minf(along, _open_tiles - along))


func _measure(track: RallyTrack) -> void:
	_length = track.length()
	# The grass of the outer side lies from the hedge's end to its start.
	var run := LoopB.HEDGE_RUN
	_open_from = _progress(track, Vector2(run.z, run.w))
	_open_tiles = fposmod(_progress(track, Vector2(run.x, run.y)) - _open_from, _length)
	var samples := ceili(_length / SAMPLE_TILES)
	var shallow := _progress(track, LoopB.SHALLOW_BEND)
	var pool := _progress(track, LoopB.BESIDE_POOL)
	for i in samples:
		var progress := _length * i / samples
		# The bend turns left, so its inside is the outer side; the pool lies on the inner one.
		_outer.append(minf(_sample(track, -1.0, progress),
			_cap(progress - shallow, Rules.EDGE_SHALLOW_HALF_TILES, Rules.EDGE_SHALLOW_DEPTH_TILES)))
		_inner.append(minf(_sample(track, 1.0, progress),
			_cap(progress - pool, Rules.EDGE_POOL_HALF_TILES, Rules.EDGE_POOL_DEPTH_TILES)))


# The deepest the grass may be this far along the road from a capped place's middle: `deep` over `half_tiles` of road
# to each side, then easing out to the full depth.
func _cap(away_tiles: float, half_tiles: float, deep: float) -> float:
	var off := absf(fposmod(away_tiles + _length / 2.0, _length) - _length / 2.0)
	var out := clampf((off - half_tiles) / Rules.EDGE_SHALLOW_RAMP_TILES, 0.0, 1.0)
	return lerpf(deep, Rules.EDGE_GRASS_DEPTH_TILES, out)


static func _progress(track: RallyTrack, spot: Vector2) -> float:
	var tile := spot + LoopB.SHIFT
	return track.nearest_progress(tile.x, tile.y)


# The depth here before any taper; a wall's places have one too, for reading between samples.
func _sample(track: RallyTrack, side: float, progress: float) -> float:
	var before := track.tangent_at(progress - BEND_HALF_TILES)
	var after := track.tangent_at(progress + BEND_HALF_TILES)
	# Positive for a right turn (clockwise on screen), whose inside is the right.
	var bend := Vector2(before.x, before.y).angle_to(Vector2(after.x, after.y)) / (2.0 * BEND_HALF_TILES)
	return depth_for(_free(track, side, progress), bend * side / Rules.EDGE_INNER_TURN_RAD_PER_TILE, INF)


# The ground from this road's edge straight out to the next road's, searched as far as the full depth needs.
func _free(track: RallyTrack, side: float, progress: float) -> float:
	var half := track.road_width / 2.0
	var enough := Rules.EDGE_GRASS_DEPTH_TILES / Rules.EDGE_GRASS_FREE_SHARE
	var free := 0.0
	while free < enough:
		var at := track.point_beside(progress, side * (half + free + FREE_STEP_TILES))
		if track.distance_to_centerline(at.x, at.y) <= half:
			break
		free += FREE_STEP_TILES
	return free
