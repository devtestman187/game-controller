## loop_b's edge strip is made with less work than before and is the same triangles: every point, normal and color, in
## the same order, as the old making kept in tests/rally/old_edge_strip.gd.
extends "res://tests/case.gd"

const Strip := preload("res://scripts/race/race_edge_strip.gd")
const Models := preload("res://scripts/models.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Old := preload("res://tests/rally/old_edge_strip.gd")



## Counts the triangles whose normal and winding are worked out.
class CountingMesher extends "res://scripts/models.gd".Mesher:
	var worked_out := 0

	func flat(a: Vector3, b: Vector3, c: Vector3, color: Color, out: Vector3) -> void:
		worked_out += 1
		super(a, b, c, color, out)

	func tri(p: PackedVector3Array, color: Color, n: PackedVector3Array, at := Vector3i(0, 1, 2)) -> void:
		worked_out += 1
		super(p, color, n, at)


func test_the_strip_is_the_same_as_made_the_old_way() -> void:
	var track := RallyTrack.by_id("loop_b") as RallyTrack
	var now := Models.Mesher.new()
	var before := Old.OldMesher.new()
	Strip.add(now, track)
	Old.add(before, track)
	check(before.triangles() > 0, "the old way made a strip")
	_same(now, before, "strip")


func test_a_disc_is_the_same_as_made_the_old_way() -> void:
	var now := Models.Mesher.new()
	var before := Old.OldMesher.new()
	# Round and long ones, of few and many corners, away from the middle, one after another.
	for segments: int in [7, 12, 48, 7]:
		for m: Models.Mesher in [now, before]:
			m.disc(Vector3(13.7, 0.018, -8.3), Vector2(0.11, 0.11), Color.RED, segments)
			m.disc(Vector3(-0.4, 0.04, 0.3), Vector2(2.2, 0.75), Color.BLUE, segments)
	_same(now, before, "discs")


func test_a_disc_works_out_no_normal() -> void:
	var m := CountingMesher.new()
	m.disc(Vector3(1.0, 0.012, 2.0), Vector2(0.1, 0.1), Color.RED, 7)
	eq(m.triangles(), 7, "triangles")
	eq(m.worked_out, 0, "triangles whose normal or winding was worked out")


func _same(now: Models.Mesher, before: Models.Mesher, what: String) -> void:
	_vectors(now.get(&"_points"), before.get(&"_points"), what + " points")
	_vectors(now.get(&"_normals"), before.get(&"_normals"), what + " normals")
	var got: PackedColorArray = now.get(&"_colors")
	var want: PackedColorArray = before.get(&"_colors")
	check(got == want, "%s colors differ: %d, want %d" % [what, got.size(), want.size()])


func _vectors(got: PackedVector3Array, want: PackedVector3Array, what: String) -> void:
	check(got == want, "%s differ: %d, want %d" % [what, got.size(), want.size()])
