## Time of one computer driver call, headless: 4 drivers on loop A, 10,000 calls, a new race whenever one ends. Prints
## one RALLY-DRIVER line.
## godot --headless --path newgame --script res://tests/measure_rally_driver.gd
## The percentile comes from the speed log's stats, whose keys say ms; here the values are microseconds.
extends SceneTree

const DriverRace := preload("res://tests/rally/driver_race.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const CALLS := 10000


func _initialize() -> void:
	var times := PackedFloat64Array()
	var races := 0
	var race: DriverRace = null
	while times.size() < CALLS:
		if race == null or race.sim.race_over():
			race = DriverRace.new([0.0, 0.5, 0.75, 1.0], races, RallySettings.new())
			races += 1
		var inputs: Dictionary[String, Steer.Kind] = {}
		for id: String in race.drivers:
			# As in a race: the driver asks first, so nothing has looked the car's new spot up for it.
			var started := Time.get_ticks_usec()
			inputs[id] = race.drivers[id].steer(race.sim)
			times.append(Time.get_ticks_usec() - started)
		race.sim.step(race.dt, inputs)
	var stats := SpeedLog.stats(times)
	var avg_us: float = stats["avg_ms"]
	var p95_us: float = stats["p95_ms"]
	print("RALLY-DRIVER calls=%d races=%d avg_us=%.1f p95_us=%.1f" % [times.size(), races, avg_us, p95_us])
	quit(0)
