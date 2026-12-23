## The `--timers` switch: off, no timer object and no line; on, the host's race prints one line of numbers every 5 s.
extends "res://tests/join_page_case.gd"

const Flags := preload("res://scripts/flags.gd")
const RaceTimers := preload("res://scripts/race/race_timers.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")
## A line is its name and then only name=number pairs ("-": the engine gave no time), so no address, code, name or
## path can be in it.
const NUMBERS_ONLY := "^TIMERS( [a-z_]+=(-|[0-9]+(\\.[0-9]+)?))+$"


## Keeps the TIMERS lines that were printed.
class Printed extends Logger:
	var lines: Array[String] = []

	func _log_message(message: String, _error: bool) -> void:
		if message.begins_with("TIMERS"):
			lines.append(message.strip_edges())


var _printed := Printed.new()
var _now_us := 0
## Each reading of the clock below moves it on by this much.
var _tick_us := 0


func _init() -> void:
	super()
	OS.add_logger(_printed)


func unmount() -> void:
	OS.remove_logger(_printed)
	super()


func _clock() -> int:
	_now_us += _tick_us
	return _now_us


func _field(line: String, key: String) -> String:
	for pair in line.split(" "):
		if pair.get_slice("=", 0) == key:
			return pair.get_slice("=", 1)
	return "missing"


## One picture of `frame_us` with 4, 1, 2, 0.5 and 0.25 ms in the five parts, in the order the host runs them.
func _picture(timers: RaceTimers, frame_us: int) -> String:
	var line := timers.start()
	var used := 0
	for part: Array in [[RaceTimers.Part.RULES, 4000], [RaceTimers.Part.WHALE, 1000], [RaceTimers.Part.CARS, 2000],
			[RaceTimers.Part.EFFECTS, 250], [RaceTimers.Part.RANKING, 500]]:
		var took: int = part[1]
		_now_us += took
		used += took
		var which: RaceTimers.Part = part[0]
		timers.done(which)
	_now_us += frame_us - used
	return line


func test_the_flag_is_off_unless_it_is_named() -> void:
	eq(Flags.parse([]).timers, false, "default")
	var on := Flags.parse(PackedStringArray(["--timers"]))
	eq(on.timers, true, "--timers")
	eq(on.errors.size(), 0, "no error for --timers")
	var bad := Flags.parse(PackedStringArray(["--timers=1"]))
	eq(bad.timers, false, "--timers=1")
	eq(bad.errors.size(), 1, "one error for --timers=1")


# 200 pictures, in turn 30 ms and 20 ms: 5000 ms, so 40 a second, and the 100 of 30 ms are late (20 is not over 20).
# The line comes at the start of the picture after them.
func test_a_line_every_5_s_with_each_part_in_ms_a_picture() -> void:
	var vp := await mount(Node.new(), Vector2i(64, 64))
	var timers := RaceTimers.new(vp, _clock)
	for i in 200:
		eq(_picture(timers, 30000 if i % 2 == 0 else 20000), "", "no line in the first 5 s")
	var line := timers.start()
	eq(_printed.lines, [line] as Array[String], "printed once")
	for want: Array in [["pictures", "200"], ["per_s", "40.0"], ["late", "100"], ["rules_ms", "4.00"],
			["whale_ms", "1.00"], ["cars_ms", "2.00"], ["ranking_ms", "0.50"], ["effects_ms", "0.25"]]:
		var key: String = want[0]
		eq(_field(line, key), want[1], key)
	for key: String in ["render_cpu_ms", "render_gpu_ms", "draws", "triangles"]:
		check(_field(line, key) != "missing", key + " is in the line")
	check(RegEx.create_from_string(NUMBERS_ONLY).search(line) != null, "numbers only: " + line)
	timers.close()


# The second window holds only its own pictures: 100 of 50 ms, 20 a second, all late, and no time in any part.
func test_the_next_line_starts_from_zero() -> void:
	var vp := await mount(Node.new(), Vector2i(64, 64))
	var timers := RaceTimers.new(vp, _clock)
	for i in 200:
		_picture(timers, 25000)
	timers.start()
	for i in 99:
		_now_us += 50000
		eq(timers.start(), "", "no line before the next 5 s")
	_now_us += 50000
	var line := timers.start()
	for want: Array in [["pictures", "100"], ["per_s", "20.0"], ["late", "100"], ["rules_ms", "0.00"]]:
		var key: String = want[0]
		eq(_field(line, key), want[1], key)
	timers.close()


func _race_on(timers_on: bool) -> void:
	await open_page()
	page.flags = Flags.parse(PackedStringArray(["--timers"] if timers_on else []))
	page.host_button.pressed.emit()
	await settle()
	host = page.host
	host.set_process(false)
	server = host.server
	host.rally.race_file = FakeRaceFile.new()
	host.rally.clock = _clock
	player()
	tick(TICK_MS)
	host.rally.button.pressed.emit()
	check(host.rally.racing(), "the race is on")


func test_off_there_is_no_timer_and_nothing_is_printed() -> void:
	_tick_us = 1000000
	await _race_on(false)
	for i in 30:
		host.rally.step(PICTURE_MS)
	eq(host.rally.speed, null, "no timer object")
	eq(_printed.lines.size(), 0, "no line")
	eq(_now_us, 0, "the clock is not read")


# The host reads the clock 6 times a picture (its start and its five parts), 10 ms on each time: every part takes
# 10 ms and a picture 60 ms. 84 pictures pass 5 s (5040 ms), so 85 steps print one line, 16.7 a second, all late.
func test_on_the_race_prints_the_five_parts() -> void:
	_tick_us = 10000
	await _race_on(true)
	for i in 85:
		host.rally.step(PICTURE_MS)
	eq(_printed.lines.size(), 1, "one line")
	var line: String = "" if _printed.lines.is_empty() else _printed.lines[0]
	for want: Array in [["pictures", "84"], ["per_s", "16.7"], ["late", "84"], ["rules_ms", "10.00"],
			["whale_ms", "10.00"], ["cars_ms", "10.00"], ["ranking_ms", "10.00"], ["effects_ms", "10.00"]]:
		var key: String = want[0]
		eq(_field(line, key), want[1], key)


func test_leaving_the_race_drops_the_timer() -> void:
	await _race_on(true)
	check(host.rally.speed != null, "a timer while the race is on")
	check(host.rally.go_back(), "left")
	eq(host.rally.speed, null, "no timer after Back")
