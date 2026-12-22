## Step time of the 8-car pack8 race, headless: 10,000 steps, a new race whenever one ends. Prints one RALLY-STEP line.
## godot --headless --path newgame --script res://tests/measure_rally_step.gd
## The percentile comes from the speed log's stats, whose keys say ms; here the values are microseconds.
extends SceneTree

const RallyTrace := preload("res://tests/rally/rally_trace.gd")
const MeasureStep := preload("res://tests/rally/measure_step.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")
const STEPS := 10000


func _initialize() -> void:
	var measure := MeasureStep.new(RallyTrace.new("pack8.json"))
	var times := measure.measure(STEPS)
	var stats := SpeedLog.stats(times)
	var avg_us: float = stats["avg_ms"]
	var p95_us: float = stats["p95_ms"]
	print("RALLY-STEP steps=%d races=%d avg_us=%.1f p95_us=%.1f" % [times.size(), measure.races, avg_us, p95_us])
	var parts := measure.split(STEPS)
	var line := "RALLY-SPLIT steps=%d step_us=%.1f" % [STEPS, parts["step"] / STEPS]
	for part: String in ["nearest", "contacts", "items", "ranking", "rest"]:
		line += " %s=%.1f%%" % [part, 100.0 * parts[part] / parts["step"]]
	print(line)
	quit(0)
