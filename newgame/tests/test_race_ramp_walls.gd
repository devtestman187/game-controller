## Nothing of a ramp, its shadow included, reaches past the road's edge: the outer wall stands on the edge and leans in.
extends "res://tests/case.gd"

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Map := preload("res://scripts/race/race_map.gd")
const Ramps := preload("res://scripts/race/race_ramps.gd")


# Every corner of the ramps' mesh as (how far from the road's middle in tiles, height in units).
func _corners(track: RallyTrack) -> Array[Vector2]:
	var arrays := Ramps.new(track).mesh(StandardMaterial3D.new()).surface_get_arrays(0)
	var out: Array[Vector2] = []
	for point: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		var spot := Vector2(point.x, point.z) / Map.UNITS_PER_TILE + Vector2(track.board_tiles) * 0.5
		out.append(Vector2(track.distance_to_centerline(spot.x, spot.y), point.y))
	return out


func test_every_ramp_corner_is_on_the_road() -> void:
	for id: String in ["loop_a", "loop_b"]:
		var track: RallyTrack = RallyTrack.by_id(id)
		var corners := _corners(track)
		check(corners.size() > 100, "%s: corners %d" % [id, corners.size()])
		var past := corners.filter(func(c: Vector2) -> bool: return c.x > track.road_width / 2.0 + 0.005)
		var farthest: Array = corners.map(func(c: Vector2) -> float: return c.x)
		eq(past.size(), 0, "%s: corners off the road, the farthest %.3f tiles" % [id, farthest.max()])


# The wall's foot is on the edge; at the lip (1.6 units high) its top stands at least 0.1 tile inside it.
func test_the_outer_wall_stands_on_the_edge_and_leans_in() -> void:
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var edge := track.road_width / 2.0
	var corners := _corners(track)
	check(corners.any(func(c: Vector2) -> bool: return c.y < 0.001 and absf(c.x - edge) < 0.005), "no foot on the edge")
	var top := corners.filter(func(c: Vector2) -> bool: return c.y > 1.55)
	check(not top.is_empty(), "no top")
	check(top.all(func(c: Vector2) -> bool: return c.x < edge - 0.1), "the top does not lean in: %s" % [top])
