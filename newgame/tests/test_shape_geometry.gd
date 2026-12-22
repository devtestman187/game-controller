## Outline math of a Shape Race piece. Expected values are worked by hand; several are the cases of today's
## pickup_reach_test.dart.
extends "res://tests/case.gd"

const Outline := preload("res://scripts/shape/shape_outline.gd")
## Positions are single precision in the engine.
const NEAR := 0.001


func _near(got: float, want: float, what: String) -> void:
	check(absf(got - want) < NEAR, "%s: got %s, want %s" % [what, got, want])


func _rect(width: float, height: float) -> Outline:
	return Outline.new(Outline.Kind.RECT, Outline.rect_corners(width, height))


func _circle(radius: float) -> Outline:
	return Outline.new(Outline.Kind.CIRCLE, PackedVector2Array(), radius)


func _triangle() -> Outline:
	return Outline.new(Outline.Kind.POLYGON,
		PackedVector2Array([Vector2(-19, 9), Vector2(0, -9), Vector2(19, 9)]))


func test_distance_to_a_circle_is_from_its_rim() -> void:
	var sun := _circle(7)
	var at := Vector2(10, 20)
	_near(sun.distance_to(Vector2(20, 20), at, 0), 3, "10 from the middle, radius 7")
	_near(sun.distance_to(at, at, 30), 0, "inside")


func test_distance_to_a_rectangle_follows_its_turn() -> void:
	var door := _rect(8, 12)
	var at := Vector2(40, 40)
	_near(door.distance_to(Vector2(50, 40), at, 0), 6, "half width 4")
	_near(door.distance_to(Vector2(50, 40), at, 90), 4, "half width 6 after a quarter turn")
	_near(door.distance_to(at, at, 0), 0, "inside")


func test_distance_to_a_triangle_is_to_its_nearest_side() -> void:
	_near(_triangle().distance_to(Vector2(0, -12), Vector2.ZERO, 0), 3, "over the apex")
	# The nearest point of the side (-19, 9)-(0, -9) is (-15.0336, 5.2423).
	_near(_triangle().distance_to(Vector2(-20, 0), Vector2.ZERO, 0), 7.2213, "beside the left side")


func test_contains_is_the_inside_of_the_turned_shape() -> void:
	var door := _rect(8, 12)
	check(not door.contains(Vector2(5, 0), Vector2.ZERO, 0), "beyond half width 4")
	check(door.contains(Vector2(5, 0), Vector2.ZERO, 90), "half width 6 when turned")
	check(_circle(7).contains(Vector2(7, 0), Vector2.ZERO, 0), "the rim counts")
	check(not _circle(7).contains(Vector2(7.1, 0), Vector2.ZERO, 0), "past the rim")


func test_bounds_follow_the_turn() -> void:
	var box := _rect(8, 12).bounds(90)
	_near(box.position.x, -6, "left")
	_near(box.position.y, -4, "top")
	_near(box.size.x, 12, "width")
	_near(box.size.y, 8, "height")
	_near(_circle(7).bounds(45).position.x, -7, "circle left")
	_near(_circle(7).bounds(45).size.y, 14, "circle height")


func test_symmetry_is_the_smallest_turn_onto_itself() -> void:
	_near(_rect(10, 10).symmetry_deg(), 90, "square")
	_near(_rect(8, 12).symmetry_deg(), 180, "rectangle")
	_near(Outline.new(Outline.Kind.REGULAR, Outline.regular_corners(3, 10)).symmetry_deg(), 120, "triangle")
	_near(_triangle().symmetry_deg(), 360, "no turning symmetry")
	_near(_circle(7).symmetry_deg(), 0, "circle")


## Today's checker asks only that every turned corner lands on a corner. A quarter turn here does: the offsets along
## the four arms are {0}, {0, 0.3}, {0, 0.15}, {0}, each within 0.206 (2 % of the radius 10.3) of the next arm's. The
## way back fails (0.3 has no corner within reach on the first arm), and a half turn fails too.
func test_symmetry_counts_one_way_as_todays_does() -> void:
	var corners := PackedVector2Array([Vector2(10, 0), Vector2(0, 10), Vector2(0, 10.3), Vector2(-10, 0),
		Vector2(-10.15, 0), Vector2(0, -10)])
	_near(Outline.new(Outline.Kind.POLYGON, corners).symmetry_deg(), 90, "repeated corners")


func test_angle_error_counts_the_symmetry() -> void:
	_near(Outline.angle_error_deg(350, 0, 360), 10, "across zero")
	_near(Outline.angle_error_deg(170, 0, 180), 10, "half turn")
	_near(Outline.angle_error_deg(100, 0, 90), 10, "quarter turn")
	_near(Outline.angle_error_deg(123, 0, 0), 0, "circle")


func test_snap_angle_is_the_nearest_look_alike_of_the_target() -> void:
	_near(Outline.snap_angle_deg(193, 0, 180), 180, "stays half way round")
	_near(Outline.snap_angle_deg(100, 0, 90), 90, "quarter turn")
	_near(Outline.snap_angle_deg(123, 0, 0), 123, "a circle keeps its angle")


func test_twins_are_found_by_a_turn_alone() -> void:
	_near(_rect(8, 12).turn_onto(_rect(12, 8)), 90, "the same rectangle on its side")
	_near(_rect(8, 12).turn_onto(_rect(8, 14)), -1, "another rectangle")
	_near(_circle(8).turn_onto(_rect(8, 8)), -1, "circle and square")
	# 3 % of the diameter 16 is 0.48.
	_near(_circle(8).turn_onto(_circle(7.7)), 0, "radius 0.3 off")
	_near(_circle(8).turn_onto(_circle(7.4)), -1, "radius 0.6 off")
