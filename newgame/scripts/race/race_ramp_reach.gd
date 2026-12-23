## Where on the board a car can stand on a ramp at all, so that a car anywhere else is not searched for. A wheel is on
## a ramp only when the road's point closest to the car's middle lies within the ramp's length and an axle before the
## lip, and the track's search grid already knows, cell by cell, which points of the road can be the closest.
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Map := preload("res://scripts/race/race_map.gd")
## A ramp is as long as the speed scene's (3 units). Here, since race_ramps.gd reads this class.
const RAMP_UNITS := 3.0

var _track: RallyTrack
var _half_base: float
var _cells: PackedByteArray


## half_base: how far the axles are from the car's middle, in units.
func _init(track: RallyTrack, half_base: float) -> void:
	_track = track
	_half_base = half_base
	var lips := PackedFloat64Array()
	for ramp in track.ramps:
		lips.append(ramp.lip_progress)
	_cells = track.cells_reaching(lips, (RAMP_UNITS + half_base) / Map.UNITS_PER_TILE)


## True when this was made for this track and these axles.
func covers(track: RallyTrack, half_base: float) -> bool:
	return track == _track and half_base == _half_base


## False only where the stance is surely zero.
func possible(at: Vector2) -> bool:
	return _track.reaches(_cells, at.x, at.y)
