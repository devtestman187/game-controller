## Cutting must not pay: at every corner of loop_b with grass inside, the fastest line found over the grass is no faster
## than the fastest one that stays on the road, without and with a boost (rally/cut_search.gd). Named with the race
## tests because the Rally group of the check has no time left for it.
extends "res://tests/rally/rally_case.gd"

const Cut := preload("res://tests/rally/cut_search.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")

## Longer than the whole stretch takes, so the boost lasts through it.
const BOOST_S := 3.0


func _b() -> RallyTrack:
	return RallyTrack.by_id("loop_b")


# The right-hand bends of the loop's ten are all inside grass, and the two left ones of the notch; the other left one, at
# the upper right, has the hedge inside.
func test_nine_corners_have_grass_inside() -> void:
	eq(Cut.bends(_b()).size(), 9, "corners searched")


func test_cutting_a_corner_does_not_pay() -> void:
	_cuts_lose(0.0)


func test_cutting_a_corner_with_a_boost_does_not_pay() -> void:
	_cuts_lose(BOOST_S)


func _cuts_lose(boost_s: float) -> void:
	var track := _b()
	var tried := Cut.lines()
	for bend in Cut.bends(track):
		var best := Cut.search(track, bend, tried, boost_s)
		check(best.road_s < INF, "%s: no line stays on the road" % bend.spot)
		check(best.cuts > 0 and best.cut_over > 0.0, "%s: no line reaches the grass" % bend.spot)
		check(best.cut_s >= best.road_s,
				"%s cut pays: got %.4f s over the grass, want at least the road's %.4f s" % [
				bend.spot, best.cut_s, best.road_s])
