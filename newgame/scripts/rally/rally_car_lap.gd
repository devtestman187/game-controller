## How far along the race one car is (rally_car.gd): the distance followed along the loop, with no wrap at the line, and
## the laps the farthest of it makes.
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")

var is_tracked := false
var tracked := 0.0
var max_tracked := 0.0


## Progress plus whole laps. Once follow has run it is the followed distance; before that, a car behind the line counts
## as negative progress, not almost a full lap.
func distance(track: RallyTrack, x: float, y: float, laps: int) -> float:
	if is_tracked:
		return tracked
	var p := track.nearest_progress(x, y)
	if laps == 0 and p > track.length() / 2.0:
		p -= track.length()
	return p + laps * track.length()


## Follows the car along the loop and returns its laps, counted by the farthest distance reached, so going back and
## forth over the line never counts twice. The first look keeps `laps`.
func follow(track: RallyTrack, x: float, y: float, laps: int) -> int:
	var first := not is_tracked
	var next := distance(track, x, y, laps)
	var length := track.length()
	if not first:
		var delta := track.nearest_progress(x, y) - fposmod(tracked, length)
		if delta > length / 2.0:
			delta -= length
		if delta < -length / 2.0:
			delta += length
		next = tracked + delta
	is_tracked = true
	tracked = next
	if first or next > max_tracked:
		max_tracked = next
	return maxi(0, floori(max_tracked / length))
