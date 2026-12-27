## The speed scene with --rules=rally: one real Rally step each picture on the recorded 8-car inputs, timed by itself.
extends "res://tests/case.gd"

const Flags := preload("res://scripts/flags.gd")
const Speed := preload("res://scripts/speed.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")
const RulesLoad := preload("res://scripts/rules_load.gd")
const Readability := preload("res://tests/readability.gd")
const RallyTrace := preload("res://tests/rally/rally_trace.gd")
const TRACE := "res://tests/traces/pack8.json"
const RULES_KEYS: Array[String] = [" rules_avg_ms=", " rules_p95_ms=", " rules_max_ms="]


func _scene(size: Vector2i, args: Array) -> Speed:
	var scene: Speed = (load("res://scenes/speed.tscn") as PackedScene).instantiate()
	scene.set("flags", Flags.parse(PackedStringArray(args)))
	await mount(scene, size)
	scene.set_process(false)
	return scene


func _json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func test_the_data_file_equals_the_trace() -> void:
	var data := RulesLoad.read_data()
	var trace := _json(TRACE)
	var keys := data.keys()
	keys.sort()
	eq(keys, ["draws", "inputs", "seed", "settings"], "only these parts ship")
	eq(data.get("settings"), trace["settings"], "settings")
	eq(data.get("seed"), trace["seed"], "seed")
	eq(data.get("draws"), trace["rng"], "draws")
	eq(data.get("inputs"), trace["inputs"], "inputs")


# The recording has 30 steps a second and the scene steps at 60: each recorded input holds for two steps.
func test_each_recorded_input_holds_for_two_steps() -> void:
	var load_ := RulesLoad.new()
	var trace := RallyTrace.new("pack8.json")
	var faults := 0
	for seat: String in trace.seats():
		for n in range(1, 401):
			# Steps 1 and 2 read recorded input 1, steps 3 and 4 input 2.
			faults += int(load_.steer(seat, n) != trace.steer(seat, (n + 1) >> 1))
	eq(faults, 0, "inputs that differ from the recording")


func test_one_step_each_picture_and_no_stand_in_loop() -> void:
	var scene := await _scene(Vector2i(1280, 800), ["--rules=rally", "--work-ms=200"])
	var rules: RulesLoad = scene.rules
	check(rules != null and rules.sim != null, "no rules running")
	if rules == null or rules.sim == null:
		return
	# Five stand-in loops of 200 ms would take a second.
	var took_ms: float = (await smallest(_five_pictures_ms.bind(scene), 500.0))[0]
	check(took_ms < 500.0, "5 pictures took %.0f ms: the stand-in loop ran" % took_ms)
	eq(rules.races, 1, "races")
	eq(rules.sim.cars.size(), 8, "cars")
	# One sixtieth of a second a step.
	check(is_equal_approx(rules.sim.time_s, rules.sim.tick / 60.0), "sim time %s" % rules.sim.time_s)


# One go: the next five pictures, as one part, in ms; each has to take one step of the rules.
func _five_pictures_ms(scene: Speed) -> Array[float]:
	# Mounting already drew some pictures.
	var before: int = scene.rules.sim.tick
	var started := Time.get_ticks_usec()
	for i in 5:
		scene._process(0.016)
	var took: Array[float] = [(Time.get_ticks_usec() - started) / 1000.0]
	eq(scene.rules.sim.tick - before, 5, "steps in 5 pictures")
	return took


func test_without_the_flag_there_are_no_rules() -> void:
	var scene := await _scene(Vector2i(1280, 800), [])
	eq(scene.get("rules"), null, "rules without the flag")


func test_a_race_that_ends_starts_again() -> void:
	var load_ := RulesLoad.new()
	load_.step()
	check(load_.sim != null, "no sim after a step")
	if load_.sim == null:
		return
	var first := load_.sim
	load_.sim.phase = load_.sim.Phase.FINISHED
	load_.step()
	eq(load_.races, 2, "races")
	check(load_.sim != first, "a new sim")
	eq(load_.sim.tick, 1, "first step of the new race")


func test_the_race_is_the_recorded_one() -> void:
	var load_ := RulesLoad.new()
	load_.step()
	check(load_.sim != null, "no sim after a step")
	if load_.sim == null:
		return
	eq(load_.sim.race_seed, int(_json(TRACE)["seed"]), "seed")
	eq(load_.sim.settings.laps, 3, "laps")
	eq(load_.sim.phase, load_.sim.Phase.COUNTDOWN, "the recording starts with a countdown")


func test_with_no_cap_120_pictures_a_second_give_60_steps_a_second() -> void:
	# 240 pictures of 1/120 s are 2 s of picture time: one step each 1/60 s is 120 steps.
	var load_ := RulesLoad.new()
	var steps := 0
	for i in 240:
		if load_.picture(1.0 / 120.0, 0) >= 0.0:
			steps += 1
	check(absi(steps - 120) <= 1, "%d steps in 2 s at 120 with no cap" % steps)


func test_with_no_cap_60_pictures_a_second_with_timing_noise_step_each_picture() -> void:
	# 60 pictures alternating 16.5 and 16.9 ms are 1 s: each is one step, so 60 steps, none skipped.
	var load_ := RulesLoad.new()
	var steps := 0
	for i in 60:
		var delta_s := 0.0165 if i % 2 == 0 else 0.0169
		if load_.picture(delta_s, 0) >= 0.0:
			steps += 1
	eq(steps, 60, "steps in 60 noisy pictures with no cap")


func test_the_rules_numbers_cover_the_same_frames_as_the_frame_numbers() -> void:
	var log := SpeedLog.new("speed",
		{"size": Vector2i(1920, 1080), "scale": 1.0, "msaa": 2, "renderer": "gl_compatibility"})
	var lines: Array[String] = []
	for i in range(1, 251):
		var line: String = log.add(100.0, {"rules_ms": float(i)})
		if line != "":
			lines.append(line)
	# Frames 1..50 are the first 5 s, left out. First window: 51..150, mean 100.5, 95th of 100 is 145, max 150.
	var first := lines[0] if lines.size() > 0 else ""
	check(first.contains(" rules_avg_ms=100.50 rules_p95_ms=145.00 rules_max_ms=150.00"), first)
	# Second window: 151..250, mean 200.5, 95th is 245, max 250.
	var second := lines[1] if lines.size() > 1 else ""
	check(second.contains(" rules_avg_ms=200.50 rules_p95_ms=245.00 rules_max_ms=250.00"), second)
	# Whole run: 51..250, mean 150.5, rank ceil(200 * 0.95) = 190 is 240, max 250.
	var final: String = log.finish()
	check(final.contains(" rules_avg_ms=150.50 rules_p95_ms=240.00 rules_max_ms=250.00"), final)


func test_the_line_and_the_panel_have_rules_numbers_only_with_the_flag() -> void:
	for with_flag: bool in [true, false]:
		var scene := await _scene(Vector2i(844, 390), ["--seconds=2"] + (["--rules=rally"] if with_flag else []))
		# The first 5 s are left out, so these pictures are put past them by the log's own frame times.
		var log: SpeedLog = scene.get("_log")
		for i in 12:
			log.add(500.0)
		if with_flag:
			# Past the 3 s countdown, where a step does next to nothing.
			var rules: RulesLoad = scene.rules
			for i in 200:
				rules.step()
		scene._process(0.016)
		scene._process(0.016)
		scene.advance(2.1)
		var line: String = scene.final_line
		for key: String in RULES_KEYS:
			eq(line.contains(key), with_flag, "'%s' with flag %s: %s" % [key, with_flag, line])
		if with_flag:
			check(not line.contains(" rules_max_ms=0.00"), "a real step takes some time: " + line)
		eq(line.contains(" work_ms=0"), with_flag, "no stand-in work with the rules: " + line)
		var text := ""
		for row: Label in scene.find_child("SpeedPanel", true, false).get_children():
			text += row.text + "\n"
		eq(text.contains("rules "), with_flag, "panel row with flag %s: %s" % [with_flag, text])
		unmount()


func test_the_panel_with_the_rules_row_is_readable_at_all_sizes() -> void:
	for size: Vector2i in SIZES:
		var scene := await _scene(size, ["--seconds=2", "--rules=rally"])
		# Frames past the first 5 s, so the panel has its rules row; large numbers make the widest rows.
		var log: SpeedLog = scene.get("_log")
		for i in 12:
			log.add(500.0, {"rules_ms": 999.99})
		scene.advance(2.1)
		await settle()
		var done: Dictionary = Readability.check(scene, Vector2(size))
		eq(done.faults, [] as Array[String], "final numbers at %s" % size)
		var rows := scene.find_child("SpeedPanel", true, false).get_child_count()
		# 2 rows that tell runs apart, 9 rows of numbers, the rules row, then sent, upscale and MetalFX.
		eq(rows, 15, "rows at %s" % size)
		unmount()


func test_the_final_line_has_the_track_grid_build_time_with_the_rules_and_0_without() -> void:
	for with_flag: bool in [true, false]:
		var scene := await _scene(Vector2i(844, 390), ["--seconds=2"] + (["--rules=rally"] if with_flag else []))
		scene.advance(2.1)
		var line: String = scene.final_line
		check(line.contains(" grid_ms="), "no grid_ms field with flag %s: %s" % [with_flag, line])
		var field := line.get_slice(" grid_ms=", 1).get_slice(" ", 0)
		if with_flag:
			check(float(field) > 0.0, "the grid took some time to build: got %s" % field)
		else:
			eq(field, "0", "grid_ms without the rules")
		unmount()
