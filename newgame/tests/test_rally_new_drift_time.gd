extends "res://tests/case.gd"
## What the new drift costs a step: four cars holding and letting go on loop_b, with and without it.

const Car := preload("res://scripts/rally/rally_car.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Track := preload("res://scripts/rally/rally_track.gd")
const Turns := preload("res://scripts/rally/rally_turns.gd")
const STEPS := 300

var _track: Track = Track.by_id("loop_b")
var _bends: Array[Turns.Turn] = Turns.of(_track)


func _step_us(new_drift: bool) -> float:
	var cars: Array[Car] = []
	for i in 4:
		var at := i * _track.length() / 4.0
		var p := _track.point_at(at)
		var t := _track.tangent_at(at)
		var car := Car.new("c%d" % i, p.x, p.y, atan2(t.y, t.x), 2.0)
		if new_drift:
			car.use_new_drift(_bends)
		cars.append(car)
	var began := Time.get_ticks_usec()
	for step in STEPS:
		var key := Steer.Kind.RIGHT if step % 60 < 20 else Steer.Kind.NONE
		for car in cars:
			car.step(1.0 / 60.0, key, _track)
	return float(Time.get_ticks_usec() - began) / STEPS


func test_the_new_drift_costs_at_most_a_tenth_of_a_ms_a_step_time() -> void:
	var more := await smallest(func() -> Array[float]: return [_step_us(true) - _step_us(false)], 100.0)
	check(more[0] <= 100.0, "us a step more: %s" % more[0])
