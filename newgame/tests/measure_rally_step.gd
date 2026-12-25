## Where a race's step time goes, headless: the rules of 4 and 8 cars by part, a RaceSession step of 1 and 4 players
## by part, and the phones' race messages per picture. Prints "MEASURE <row> <microseconds>" lines, and one "RACE
## <name> <number>" line for each race so that two versions can be seen to have run the same one. Totals come from runs
## without probes, parts from probed runs. tools/measure-step.sh sets two versions side by side.
## godot --headless --path newgame --script res://tests/measure_rally_step.gd
## The percentile comes from the speed log's stats, whose keys say ms; here the values are microseconds.
extends SceneTree

const MeasureStep := preload("res://tests/rally/measure_step.gd")
const MeasureSession := preload("res://tests/rally/measure_session.gd")
const Probe := preload("res://tests/rally/step_split_probe.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")
## Racing steps of each run: 20 s of racing, so that six runs in turns stay near a minute.
const STEPS := 1200


func _initialize() -> void:
	for cars: int in [4, 8]:
		_rules(cars)
	var around := MeasureSession.new()
	for players: int in [1, 4]:
		_session(around, players)
	_stats("messages.4phones", around.messages(4, STEPS))
	quit(0)


func _rules(cars: int) -> void:
	var race := "rules.%dcars" % cars
	var measure := MeasureStep.new(cars)
	var times := measure.measure(STEPS)
	print("RACE %s %d" % [race, MeasureStep.fingerprint(measure.last_sim)])
	_stats(race + ".step", times)
	_stats(race + ".drivers", measure.driver_times)
	var parts := measure.split(STEPS)
	print("RACE %s.probed %d" % [race, MeasureStep.fingerprint(measure.last_sim)])
	var keys: Array[String] = ["step", "drivers"]
	keys.append_array(Probe.PARTS)
	for key in keys:
		_line("%s.probed.%s" % [race, key], parts[key])
		if key != "step":
			_line("%s.probed.%s.search" % [race, key], parts[key + "_search"])


func _session(around: MeasureSession, players: int) -> void:
	var race := "session.%dplayers" % players
	_stats(race + ".step", around.session(players, STEPS))
	var parts: Dictionary[String, float] = {}
	_stats(race + ".probed.step", around.session(players, STEPS, parts, true))
	for key: String in ["inputs", "blend", "sim", "times", "order"]:
		_line("%s.probed.%s" % [race, key], parts[key])


func _stats(row: String, times: Array[float]) -> void:
	var stats := SpeedLog.stats(times)
	var avg_us: float = stats["avg_ms"]
	var p95_us: float = stats["p95_ms"]
	_line(row + ".avg", avg_us)
	_line(row + ".p95", p95_us)


func _line(row: String, usec: float) -> void:
	print("MEASURE %s %.2f" % [row, usec])
