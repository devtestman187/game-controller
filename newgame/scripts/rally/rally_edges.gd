## The rule of loop_b's edges: for a side and a progress, whether a wall or grass lies there, and how far a car's middle
## may pass the road's edge. Sides are -1 (left of the way of travel, outer) and 1 (right, inner). The hedge's run is
## a wall; the grass is everywhere else. The depths were measured along the road beforehand, are stored
## (rally_edges_loop_b.gd) and are read between the samples.
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const Stored := preload("res://scripts/rally/rally_edges_loop_b.gd")

enum Kind { WALL, GRASS }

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
		edges._read(track)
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


## How far past the road's edge the rules let a car's middle go: depth(), less room for the car's side at the hedge.
## Negative at the wall; the room comes in over the same road as the grass goes out.
func hold_depth(side: float, progress: float) -> float:
	if side > 0.0:
		return depth(side, progress)
	if kind(side, progress) == Kind.WALL:
		return -Rules.EDGE_WALL_CAR_SIDE_TILES
	var along := fposmod(progress - _open_from, _length)
	return depth(side, progress) - Rules.EDGE_WALL_CAR_SIDE_TILES * (1.0 - _taper(minf(along, _open_tiles - along)))


func _read(track: RallyTrack) -> void:
	_length = track.length()
	var open := Stored.numbers(Stored.OPEN)
	_open_from = open[0]
	_open_tiles = open[1]
	_outer = Stored.numbers(Stored.OUTER)
	_inner = Stored.numbers(Stored.INNER)
