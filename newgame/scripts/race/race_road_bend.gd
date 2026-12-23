## How the road runs and bends along a track, worked out once: a running picture only looks it up.
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")

## One entry of the table per this much road: far finer than any corner.
const CELL_TILES := 0.25
## The bend of a spot is taken over this much road, centered on it, so that one kink of the spline is no corner.
const SPAN_TILES := 1.0

var _length := 0.0
var _heading_rad := PackedFloat32Array()
# Positive turns right, the way the heading grows.
var _bend_deg_per_tile := PackedFloat32Array()


func _init(track: RallyTrack) -> void:
	_length = track.length()
	for i in ceili(_length / CELL_TILES):
		var at := minf((i + 0.5) * CELL_TILES, _length)
		_heading_rad.append(_heading_at(track, at))
		var turned := angle_difference(_heading_at(track, at - SPAN_TILES / 2.0),
				_heading_at(track, at + SPAN_TILES / 2.0))
		_bend_deg_per_tile.append(rad_to_deg(turned) / SPAN_TILES)


## The road's heading at `progress` tiles along the loop, however many laps that is.
func heading_rad(progress: float) -> float:
	return _heading_rad[_cell(progress)]


func bend_deg_per_tile(progress: float) -> float:
	return _bend_deg_per_tile[_cell(progress)]


func _cell(progress: float) -> int:
	return mini(int(fposmod(progress, _length) / CELL_TILES), _heading_rad.size() - 1)


static func _heading_at(track: RallyTrack, progress: float) -> float:
	var along := track.tangent_at(progress)
	return atan2(along.y, along.x)
