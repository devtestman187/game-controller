## A ramp on half the road. A car that drives forward over its lip on that half jumps.
extends RefCounted

const Rules := preload("res://scripts/rally/rally_rules.gd")

## Where along the loop (arc length, tiles) the car leaves the ramp.
var lip_progress: float
## The half of the road it covers: -1 the left of the heading, 1 the right.
var side: float
## Straight road after the lip, in tiles; no jump is longer.
var straight_after: float


func _init(at_progress: float, half: float, straight: float) -> void:
	lip_progress = at_progress
	side = half
	straight_after = straight


## The length of a jump from this ramp under the jump length setting.
func jump_length(jump_tiles: float) -> float:
	return minf(clampf(jump_tiles, Rules.JUMP_TILES_MIN, Rules.JUMP_TILES_MAX), straight_after)


## How far past the lip a car is that just drove forward over it on this ramp's half, going from `from_progress` to
## `to_progress`, `lateral` tiles right of the middle; else -1.
func passed_by(track_length: float, from_progress: float, to_progress: float, lateral: float) -> float:
	var moved := fposmod(to_progress - from_progress, track_length)
	var to_lip := fposmod(lip_progress - from_progress, track_length)
	var backward := moved > track_length / 2.0
	if backward or to_lip <= 0.0 or to_lip > moved or lateral * side <= 0.0:
		return -1.0
	return moved - to_lip
