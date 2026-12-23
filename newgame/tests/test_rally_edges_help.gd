## Light help at loop_b's edges: it takes hold of a car within 0.085 tile of the road's edge, whatever its nose does, and on
## the grass it points the car 25 degrees back toward the road. All on the left straight, where the right side is grass.
## Help turns at 3 radians a second, so 0.05 radians in one step.
extends "res://tests/rally/rally_case.gd"

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Help := preload("res://scripts/rally/steering_help.gd")

const DT := 1.0 / 60.0
const SHIFT := Vector2(1.55, 1.8)


func _b() -> RallyTrack:
	return RallyTrack.by_id("loop_b")


## A car `lateral` right of the road's middle on the left straight, turned `turn_deg` from along it (right positive).
func _car(lateral: float, turn_deg: float) -> RallyCar:
	var p := _b().nearest_progress(SHIFT.x, 4.2 + SHIFT.y)
	var at := _b().point_beside(p, lateral)
	var t := _b().tangent_at(p)
	return RallyCar.new("p", at.x, at.y, atan2(t.y, t.x) + deg_to_rad(turn_deg))


## The nose's angle from along the road, positive to the right.
func _nose(car: RallyCar) -> float:
	var t := _b().tangent_at(_b().nearest_progress(car.x, car.y))
	return angle_difference(atan2(t.y, t.x), car.heading)


func test_help_takes_hold_0_085_tile_inside_the_edge() -> void:
	# 0.92 out of a half road of 1: inside the 0.085 margin (from 0.915), outside loop_a's 0.05. 20 degrees = 0.349 rad, less one step's 0.05.
	var car := _car(0.92, 20.0)
	car.step(DT, Steer.Kind.NONE, _b(), Help.Help.LIGHT)
	near(_nose(car), 0.299, 0.005, "nose after one step")


func test_help_straightens_a_car_by_the_edge_whose_nose_points_in() -> void:
	# -10 degrees = -0.175 rad, plus one step's 0.05.
	var car := _car(0.96, -10.0)
	car.step(DT, Steer.Kind.NONE, _b(), Help.Help.LIGHT)
	near(_nose(car), -0.125, 0.005, "nose after one step")


func test_help_points_a_car_on_the_grass_25_degrees_back_toward_the_road() -> void:
	# The first step only finds the grass; ten more steps turn up to 0.5 rad, past the 25 degrees (0.436 rad).
	var car := _car(1.1, 0.0)
	for i in 11:
		car.step(DT, Steer.Kind.NONE, _b(), Help.Help.LIGHT)
	check(car.edges.on_grass(), "still on the grass")
	near(_nose(car), -0.436, 0.02, "nose on the grass")
