## One race for one player, as it ran before the session learned to take a list of players.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")


# The expected values are a recording: they come from a run of the code at commit 8fe8d6663 (the session with the fixed
# "you"), and were not worked out by hand. They must not move when the session changes.
func test_one_player_races_the_same_race_as_before_the_list_of_players() -> void:
	var options := Options.new()
	# The recording is of loop_a.
	options.track_id = "loop_a"
	options.laps = 2
	options.car_speed = 3.0
	var session := RaceSession.new(options, 21)
	# The recording is older than the bump, which moves cars: the race is run with today's soft push alone. It is older
	# than the drivers' own lines too.
	session.sim.settings.bump = false
	session.sim.settings.driver_lines = false
	var script := RallyDriver.new(RaceSession.PLAYER_ID, 1.0, 99)
	for frame in 5000:
		if session.race_over():
			break
		session.advance(1.0 / 60.0, script.steer(session.sim))
	var you: RallyCar = session.sim.cars[RaceSession.PLAYER_ID]
	eq(session.places(), ["you", "cpu2", "cpu1", "cpu3"] as Array[String], "places")
	eq(session.sim.finish_ticks, {"you": 936, "cpu2": 971, "cpu1": 1000, "cpu3": 1006} as Dictionary[String, int],
			"finish ticks")
	eq(session.sim.tick, 1006, "steps run")
	eq("%.6f %.6f %d" % [you.x, you.y, you.bolts], "1.601968 3.691431 9", "the player's car at the end")
