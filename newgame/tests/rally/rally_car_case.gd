## Base of the car test files: the cars and tracks of today's Dart car tests.
extends "res://tests/rally/rally_case.gd"

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Data := preload("res://scripts/rally/rally_track_data.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const DT := 1.0 / 60.0

var _wide: RallyTrack


## Loop A's line with a road so wide that no test car touches a wall.
func wide() -> RallyTrack:
	if _wide == null:
		_wide = RallyTrack.new("wide", Data.loop_a_waypoints(), [], [], 0.0)
		_wide.road_width = 100.0
	return _wide


func loop_a() -> RallyTrack:
	return RallyTrack.by_id("loop_a")


## On the top straight, pointing right.
func new_car() -> RallyCar:
	return RallyCar.new("p", 5.5, 2.5, 0.0)


func drive(car: RallyCar, steer: Steer.Kind, seconds: float, track: RallyTrack = null) -> void:
	for i in roundi(seconds / DT):
		car.step(DT, steer, wide() if track == null else track)


## Holds the steer until the drift starts.
func drifting_car(steer := Steer.Kind.RIGHT) -> RallyCar:
	var car := new_car()
	for i in 300:
		if car.drifting():
			break
		car.step(DT, steer, wide())
	check(car.drifting(), "a held steer starts a drift")
	return car
