## A car far from every ramp is not searched for, and no car on a ramp is ever taken for one far from it. The stance
## asked without the shortcut is the measure.
extends "res://tests/case.gd"

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Data := preload("res://scripts/rally/rally_track_data.gd")
const Ramps := preload("res://scripts/race/race_ramps.gd")
const Reach := preload("res://scripts/race/race_ramp_reach.gd")

## A car's axles from its middle in units: the model's 1.25, and at the largest car size setting, 1.6.
const HALF_BASES: Array[float] = [1.25, 2.0]
## Places are tried this far apart, and this far past the board on every side, in tiles.
const SPACING_TILES := 0.1
const PAST_TILES := 3.0


## The loop, counting how often the nearest point of the road is asked for.
class Counted extends RallyTrack:
	var asked := 0

	func nearest_progress(x: float, y: float) -> float:
		asked += 1
		return super(x, y)


func test_a_car_far_from_every_ramp_is_not_searched_for() -> void:
	var track := Counted.new("loop_a", Data.loop_a_waypoints(), Data.loop_a_items(), Data.loop_a_corners(),
		Data.LOOP_A_RABBIT_PROGRESS_TILES)
	track.ramps = Data.loop_a_ramps()
	var reach := Reach.new(track, 1.25)
	# A tile and a half past a lip: behind that ramp, and far short of the other one, half a loop on.
	var spot := track.point_at(track.ramps[0].lip_progress + 1.5)
	track.asked = 0
	eq(Ramps.stance(track, Vector2(spot.x, spot.y), 0.0, 1.25, reach), Vector2.ZERO, "stance")
	eq(track.asked, 0, "searches for the road")


func test_the_shortcut_never_changes_a_stance() -> void:
	for id: String in ["loop_a", "loop_b"]:
		var track: RallyTrack = RallyTrack.by_id(id)
		for half_base in HALF_BASES:
			_compare(track, half_base)


func test_a_reach_is_for_its_own_track_and_axles() -> void:
	var track: RallyTrack = RallyTrack.by_id("loop_a")
	var reach := Reach.new(track, 1.25)
	eq(reach.covers(track, 1.25), true, "as made")
	eq(reach.covers(track, 2.0), false, "longer axles")
	eq(reach.covers(RallyTrack.by_id("loop_b") as RallyTrack, 1.25), false, "another track")


func _compare(track: RallyTrack, half_base: float) -> void:
	var reach := Reach.new(track, half_base)
	var on_ramp := 0
	var changed := 0
	var across := int((track.board_tiles.x + 2.0 * PAST_TILES) / SPACING_TILES)
	var down := int((track.board_tiles.y + 2.0 * PAST_TILES) / SPACING_TILES)
	for i in across:
		for j in down:
			var at := Vector2(i, j) * SPACING_TILES - Vector2.ONE * PAST_TILES
			# A heading that turns from place to place.
			var yaw := (i + j) * 0.7
			var want := Ramps.stance(track, at, yaw, half_base)
			on_ramp += 1 if want != Vector2.ZERO else 0
			changed += 1 if Ramps.stance(track, at, yaw, half_base, reach) != want else 0
	check(on_ramp > 100, "%s, axles %.2f: places on a ramp %d" % [track.id, half_base, on_ramp])
	eq(changed, 0, "%s, axles %.2f: stances changed" % [track.id, half_base])
