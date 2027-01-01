## The room at the start of the wide loop: rows far enough apart that the cars on the big screen stand clear of each
## other, the rabbit away until the last car is past its path, and no lap or time for the line crossed from behind.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const View := preload("res://scripts/race/race_party_view.gd")
const Frame := preload("res://scripts/race/race_party_frame.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const CarTimes := preload("res://scripts/rally/rally_car_times.gd")

const SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1280, 720)]
## The most of a car that another may cover on the screen; cars in one lane may cover none of each other.
const COVER_MOST := 0.25


# Four seats, all driven by the computer.
func _race(track_id := "loop_b") -> RaceSession:
	var players: Array[RacePlayer] = []
	for color in 4:
		players.append(RacePlayer.new("s%d" % color, color))
	var options := Options.new()
	options.track_id = track_id
	var race := RaceSession.new(options, 7, players)
	for player in players:
		race.set_away(player.id, true)
	return race


# How far into the race the car furthest back is; below 0 it is behind the line.
func _last_car_at(race: RaceSession) -> float:
	var out := INF
	for car: RallyCar in race.sim.cars.values():
		out = minf(out, car.race_distance(race.sim.track))
	return out


# A crossing from 2.5 to 3.3 s would be on the road at "Go!", 3 s, with a car of the third row standing in it. The
# next one is a period of 12 s later, 14.5, warned from 13: by then every car has left.
func test_the_rabbit_keeps_away_until_the_last_car_is_past_its_path() -> void:
	var race := _race()
	var sim := race.sim
	sim.world.rabbit.first_start_s = 2.5
	# The rabbit's spot seen from the line: behind it, so below 0.
	var spot := sim.track.rabbit_progress - sim.track.length()
	var out_at: Array[float] = []
	while sim.time_s < 12.0:
		race.run_for(RaceSession.STEP_S)
		var rabbit := sim.world.rabbit
		if (rabbit.warning_at(sim.time_s) or rabbit.active_at(sim.time_s)) and out_at.is_empty():
			out_at.append(sim.time_s)
	check(out_at.is_empty(), "the rabbit or its warning was out at %s s" % [out_at])
	check(_last_car_at(race) > spot, "the last car is past the spot by 12 s")
	check(sim.world.rabbit.warning_at(13.5), "no warning at 13.5 s for the crossing at 14.5")
	check(sim.world.rabbit.active_at(14.6), "no crossing at 14.6 s")


# The first car starts 0.55 behind the line, ahead of the spot; the fourth 4.15 behind, 1.25 short of it. The rabbit
# must not be let back while that one is still coming, however early the others pass.
func test_the_rabbit_waits_for_a_car_that_is_still_behind() -> void:
	var race := _race()
	var sim := race.sim
	sim.world.rabbit.first_start_s = 6.0
	while sim.countdown_remaining_s() > 0.0:
		race.run_for(RaceSession.STEP_S)
	var held: RallyCar = sim.cars[race.places()[3]]
	var x := held.x
	var y := held.y
	while sim.time_s < 20.0:
		# Kept on its start spot.
		held.x = x
		held.y = y
		race.run_for(RaceSession.STEP_S)
	check(not sim.world.rabbit.active_at(18.1), "the rabbit crosses at 18 s with a car still behind its path")


func test_the_paired_grid_keeps_its_rabbit() -> void:
	var race := _race("loop_a")
	race.sim.world.rabbit.first_start_s = 2.5
	check(race.sim.world.rabbit.warning_at(1.5), "no warning at 1.5 s")
	check(race.sim.world.rabbit.active_at(2.6), "no crossing at 2.6 s")


func test_crossing_the_line_from_the_start_counts_no_lap_and_no_time() -> void:
	var race := _race()
	while _last_car_at(race) < 1.0 and race.sim.time_s < 30.0:
		race.run_for(RaceSession.STEP_S)
	check(_last_car_at(race) >= 1.0, "every car crossed the line")
	for id: String in race.sim.cars:
		var car: RallyCar = race.sim.cars[id]
		eq(car.laps_completed, 0, "%s laps" % id)
		eq(race.times_of(id).last_s, CarTimes.NO_TIME, "%s lap time" % id)


# The box on the screen of the car as it is drawn: its body, its wheels and its key; the driver sits above them.
func _car_box(view: View, id: String) -> Rect2:
	var body := view.cars[id] as MeshInstance3D
	var points: PackedVector3Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	points = points.duplicate()
	points.append_array(Frame.fittings(body.get_meta("vehicle")))
	var box := Rect2(view.camera.unproject_position(body.global_transform * points[0]), Vector2.ZERO)
	for p in points:
		box = box.expand(view.camera.unproject_position(body.global_transform * p))
	return box


func test_cars_on_the_big_screen_stand_clear_of_each_other_at_the_count() -> void:
	for size in SCREENS:
		var race := _race()
		var view := View.new()
		await mount(view, size)
		view.show_session(race)
		var order := race.places()
		for i in order.size():
			for j in range(i + 1, order.size()):
				var one := _car_box(view, order[i])
				var two := _car_box(view, order[j])
				var share := one.intersection(two).get_area() / minf(one.get_area(), two.get_area())
				# Rows two apart share a lane.
				var most := 0.0 if (j - i) % 2 == 0 else COVER_MOST
				check(share <= most, "%s: rows %d and %d cover %.3f, at most %.2f" % [size, i, j, share, most])
		unmount()
