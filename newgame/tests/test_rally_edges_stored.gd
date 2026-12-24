## loop_b's edges are stored (rally_edges_loop_b.gd), not searched for in the game: the stored numbers are the measured
## ones to the last bit, and the first ask of a track asks the road nothing.
extends "res://tests/rally/rally_case.gd"

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const RallyEdges := preload("res://scripts/rally/rally_edges.gd")
const LoopB := preload("res://scripts/rally/rally_track_loop_b.gd")
const Measure := preload("res://tests/rally/edges_measure.gd")

const STALE := "stored edges are stale: run godot --headless --path newgame --script res://tests/make_rally_edges.gd"


## loop_b's road, counting the searches asked of it.
class CountingTrack extends "res://scripts/rally/rally_track.gd":
	var searches := 0

	func point_beside(progress: float, lateral: float) -> RallyVec:
		searches += 1
		return super(progress, lateral)

	func tangent_at(progress: float) -> RallyVec:
		searches += 1
		return super(progress)

	func nearest_progress(x: float, y: float) -> float:
		searches += 1
		return super(x, y)

	func distance_to_centerline(x: float, y: float) -> float:
		searches += 1
		return super(x, y)


func test_the_stored_edges_are_the_measured_ones_to_the_last_bit() -> void:
	var track := RallyTrack.by_id("loop_b") as RallyTrack
	var stored := RallyEdges.of(track) as RallyEdges
	var measured := Measure.measure(track)
	check(measured.outer.size() > 0, "something was measured")
	eq(stored.get(&"_open_from"), measured.open_from, "open_from; " + STALE)
	eq(stored.get(&"_open_tiles"), measured.open_tiles, "open_tiles; " + STALE)
	_same(stored.get(&"_outer"), measured.outer, "outer")
	_same(stored.get(&"_inner"), measured.inner, "inner")


func _same(got: PackedFloat64Array, want: PackedFloat64Array, side: String) -> void:
	eq(got.size(), want.size(), "%s samples; %s" % [side, STALE])
	var off := 0
	for i in mini(got.size(), want.size()):
		off += int(got[i] != want[i])
	eq(off, 0, "%s depths that differ; %s" % [side, STALE])


func test_the_first_ask_of_a_track_searches_nothing() -> void:
	var no_items: Array[RallyTrack.ItemSpec] = []
	var no_corners: Array[RallyTrack.CornerSpec] = []
	var track := CountingTrack.new("loop_b", LoopB.waypoints(), no_items, no_corners, 0.0)
	check(RallyEdges.of(track) != null, "loop_b has edges")
	eq(track.searches, 0, "searches of the road on the first ask")
