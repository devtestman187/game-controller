extends "res://tests/case.gd"

const Readability := preload("res://tests/readability.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")


func _new_log() -> SpeedLog:
	return SpeedLog.new("speed",
		{"size": Vector2i(1920, 1080), "scale": 1.0, "msaa": 2, "renderer": "gl_compatibility"})


func test_stats_on_a_hand_worked_list() -> void:
	# 20 values, sum 10*10 + 7*16 + 21 + 25 + 40 = 298. Nearest-rank p95 is the 19th smallest of 20.
	var ms: Array[float] = [40, 10, 10, 10, 10, 10, 16, 16, 16, 16, 25, 10, 10, 10, 10, 10, 16, 16, 16, 21]
	var s: Dictionary = SpeedLog.stats(ms)
	eq(s.frames, 20, "frames")
	check(is_equal_approx(s.avg_ms, 14.9), "avg %s" % s.avg_ms)
	eq(s.p95_ms, 25.0, "p95")
	eq(s.max_ms, 40.0, "max")
	eq(s.over20, 3, "over 20")
	eq(s.over33, 1, "over 33.3")


func test_limits_are_strict() -> void:
	var s: Dictionary = SpeedLog.stats([20.0, 33.3] as Array[float])
	eq(s.over20, 1, "over 20")
	eq(s.over33, 0, "over 33.3")


func test_first_5_s_left_out_then_a_line_every_10_s() -> void:
	var log := _new_log()
	for i in 10:
		eq(log.add(500.0), "", "warm-up frame")
	var lines: Array[String] = []
	for i in 250:
		var line: String = log.add(100.0, {"gpu_ms": 3.0, "cpu_ms": 2.0, "draws": 40, "prims": 900,
			"static_mb": 12.5})
		if line != "":
			lines.append(line)
			eq((i + 1) % 100, 0, "line at recorded frame %d" % (i + 1))
	eq(lines.size(), 2, "window lines in 25 s")
	eq(lines[0] if lines.size() > 0 else "",
		"SPEED scene=speed seconds=10.0 frames=100 avg_ms=100.00 p95_ms=100.00 max_ms=100.00 over20=100 over33=100"
		# 100 frames in 10 s are 10 pictures a second.
		+ " per_s=10.0 gpu_ms=3.00 cpu_ms=2.00 draws=40 prims=900 static_mb=12.5 size=1920x1080 scale=1.00 msaa=2"
		+ " renderer=gl_compatibility", "window line")
	var final: String = log.finish({"sent": 7})
	check(final.begins_with("SPEED-FINAL scene=speed seconds=25.0 frames=250 avg_ms=100.00 "), final)
	check(final.ends_with(" renderer=gl_compatibility sent=7"), final)


## 5 s of warm-up, then 250 frames of 100 ms: 25 s, 10 pictures a second. Draws and memory share a row, so the
## panel has room for the pacing row.
func test_the_rows_say_pictures_a_second_and_stay_eight() -> void:
	var log := _new_log()
	for i in 10:
		log.add(500.0)
	for i in 250:
		log.add(100.0, {"draws": 40, "prims": 900, "static_mb": 12.5})
	log.finish()
	var rows := log.screen_rows()
	eq(rows[0], "speed: 250 frames, 25 s, 10.0 a second", "first row")
	check(rows.has("draws 40   triangles 900   memory 12.5 MB"), "joined row in %s" % [rows])
	eq(rows.size(), 8, "rows without the rules row")


func test_final_numbers_on_screen_are_readable() -> void:
	var log := _new_log()
	for i in 50:
		log.add(100.0)
	for i in 3000:
		log.add(99.0, {"gpu_ms": 123.45, "cpu_ms": 123.45, "draws": 9999, "prims": 999999, "static_mb": 999.9})
	log.finish()
	for size: Vector2i in SIZES:
		var panel: Control = SpeedLog.panel(log.screen_rows(), Vector2(size))
		await mount(panel, size)
		var r: Dictionary = Readability.check(panel, Vector2(size))
		eq(r.faults, [] as Array[String], "faults at %s" % size)
		check(r.seen >= 8, "rows seen %d" % r.seen)
