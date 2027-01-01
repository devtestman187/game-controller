## The runner itself, each run a Godot start of its own on planted tests. Which files --only and --skip leave is
## test_file_filter.gd's.
extends "res://tests/case.gd"


## Every run the tests below ask for. They go AT_ONCE at a time and not one by one.
const RUNS: Array[Array] = [["--fixtures"], ["--fixtures=none"], ["--fixtures=filter"],
	["--fixtures=filter", "--only=test_", "--skip=test_beta_"], ["--fixtures=leaves"],
	["--fixtures=slow", "--limit-ms=500"], ["--fixtures=hung", "--limit-ms=500"],
	["--fixtures=seed"], ["--fixtures=seed", "--seed=7"]]
const AT_ONCE := 4

## By flags: a run's exit code and what it printed.
static var _done: Dictionary[Array, Array] = {}


## The exit code and the output of the run with these flags; the first call makes all of RUNS.
func _runner(flags: Array) -> Array:
	check(RUNS.has(flags), "%s is one of RUNS" % [flags])
	if _done.is_empty():
		for first in range(0, RUNS.size(), AT_ONCE):
			_run_together(RUNS.slice(first, first + AT_ONCE))
	return _done.get(flags, [-1, ""])


func _run_together(runs: Array[Array]) -> void:
	var threads: Array[Thread] = []
	for flags in runs:
		var thread := Thread.new()
		eq(thread.start(_start_runner.bind(flags)), OK, "a thread for %s" % [flags])
		threads.append(thread)
	for i in threads.size():
		_done[runs[i]] = threads[i].wait_to_finish()


func _start_runner(flags: Array) -> Array:
	var out := []
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/run.gd", "--"]
	args.append_array(flags)
	var code := OS.execute(OS.get_executable_path(), args, out, true)
	return [code, "\n".join(PackedStringArray(out)).replace("\r", "")]


## Checks the run's exit code and that each of `lines` is in its output. Returns the output.
func _says(flags: Array, code: int, lines: Array[String]) -> String:
	var r := _runner(flags)
	eq(r[0], code, "exit code")
	var text: String = r[1]
	for line in lines:
		check(text.contains(line), "missing line: " + line)
	return text


func test_planted_failures_end_with_1() -> void:
	_says(["--fixtures"], 1, ["PASS test_planted.gd test_that_passes", "FAIL test_planted.gd test_that_fails",
		"FAIL test_planted.gd test_that_hits_an_error", "FAIL test_planted.gd test_that_checks_nothing",
		"FAIL test_planted_broken.gd: script failed to load", "FAIL test_planted_empty.gd: no tests in file",
		"RESULT: FAIL 5 of 6"])


func test_a_run_with_no_tests_fails() -> void:
	_says(["--fixtures=none"], 1, ["RESULT: FAIL 0 of 0"])


func test_no_filter_runs_every_file() -> void:
	var text := _says(["--fixtures=filter"], 0, ["PASS test_alpha_one.gd test_passes",
		"PASS test_beta_two.gd test_passes", "RESULT: PASS 2"])
	check(not text.contains("FILTER"), "a FILTER line printed with no filter")
	check(not text.contains("SKIPPED"), "a SKIPPED line with nothing skipped")


func test_the_flags_reach_the_filter_and_are_said() -> void:
	var text := _says(["--fixtures=filter", "--only=test_", "--skip=test_beta_"], 0,
		["PASS test_alpha_one.gd test_passes", "RESULT: PASS 1", "FILTER only=test_ skip=test_beta_"])
	check(not text.contains("test_beta_two.gd"), "beta ran under --skip=test_beta_")


## Without the flag every host draws with 1, and nothing is said of it.
func test_the_seed_asked_for_is_every_hosts_and_is_said() -> void:
	_says(["--fixtures=seed", "--seed=7"], 0, ["SEED 7\n", "RESULT: PASS 1"])
	var usual := _says(["--fixtures=seed"], 1, ["the host's seed: got 1, want 7", "RESULT: FAIL 1 of 1"])
	check(not usual.contains("SEED"), "a SEED line with no --seed")


## tools/newgame-tests.sh reads these lines for its list of the slowest files.
func test_each_file_prints_its_time_once_in_whole_ms() -> void:
	var text: String = _runner(["--fixtures=filter"])[1]
	var line := RegEx.create_from_string("(?m)^TIME (\\S+) \\d+$")
	var files: Array[String] = []
	for found in line.search_all(text):
		files.append(found.get_string(1))
	eq(files, ["test_alpha_one.gd", "test_beta_two.gd"] as Array[String], "one TIME line per file")


func test_a_test_past_the_limit_ends_the_run_and_is_named() -> void:
	var text := _says(["--fixtures=slow", "--limit-ms=500"], 1,
		["FAIL runner: over 500 ms, in test_slow.gd test_that_blocks", "RESULT: FAIL 1 of 2"])
	check(not text.contains("test_that_comes_after"), "no test after the limit")


func test_a_test_that_waits_for_ever_is_ended_and_named() -> void:
	_says(["--fixtures=hung", "--limit-ms=500"], 1,
		["FAIL runner: over 500 ms, in test_hung.gd test_that_waits_for_ever", "RESULT: FAIL 1 of 1"])


func test_what_a_test_changed_of_the_engine_is_put_back() -> void:
	_says(["--fixtures=leaves"], 1, ["PASS test_leaves.gd test_1_changes_the_engine",
		"PASS test_leaves.gd test_2_finds_it_as_it_was"])


func test_an_error_while_a_tests_scene_goes_is_that_tests_own() -> void:
	_says(["--fixtures=leaves"], 1, ["FAIL test_leaves.gd test_3_fails_at_the_exit: ",
		"PASS test_leaves.gd test_4_is_not_blamed", "FAIL test_leaves.gd test_5_fails_at_the_end: ",
		"PASS test_leaves.gd test_6_is_not_blamed_either"])


## So that a log shows how near a passed limit was.
func test_a_passed_measurement_says_its_milliseconds() -> void:
	_says(["--fixtures=leaves"], 1, ["MEASURED 2.50 ms at most of 2 parts, limit 8.00, goes 2\nPASS test_leaves.gd test_9_"])


## Three fail: 3, 5 and 8. Of nine, the one that could not look is in neither count.
func test_a_test_that_could_not_look_is_counted_as_skipped_and_hides_no_fault() -> void:
	_says(["--fixtures=leaves"], 1, ["SKIP test_leaves.gd test_7_cannot_look: planted",
		"FAIL test_leaves.gd test_8_fails_before_it_cannot_look: planted fault", "SKIPPED 1\n", "RESULT: FAIL 3 of 8"])
