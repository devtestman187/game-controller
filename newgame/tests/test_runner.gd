extends "res://tests/case.gd"


## Every run the tests below ask for. A run is a Godot start of its own, so they go AT_ONCE at a time and not one by one.
const RUNS: Array[Array] = [["--fixtures"], ["--fixtures=none"], ["--fixtures=filter"],
	["--fixtures=filter", "--only=test_alpha_"], ["--fixtures=filter", "--skip=test_alpha_"],
	["--fixtures=filter", "--only=test_", "--skip=test_beta_"], ["--fixtures=filter", "--only=test_alpha_,test_beta_"],
	["--fixtures=filter", "--skip=test_alpha_,test_beta_"], ["--fixtures=filter", "--skip=test_nothing_,test_alpha_"],
	["--fixtures=filter", "--only=test_alpha_,"], ["--fixtures=filter", "--only=test_nothing_"]]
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


func test_planted_failures_end_with_1() -> void:
	var r := _runner(["--fixtures"])
	eq(r[0], 1, "exit code")
	var text: String = r[1]
	for line: String in ["PASS test_planted.gd test_that_passes", "FAIL test_planted.gd test_that_fails",
			"FAIL test_planted.gd test_that_hits_an_error", "FAIL test_planted.gd test_that_checks_nothing",
			"FAIL test_planted_broken.gd: script failed to load", "FAIL test_planted_empty.gd: no tests in file",
			"RESULT: FAIL 5 of 6"]:
		check(text.contains(line), "missing line: " + line)


func test_a_run_with_no_tests_fails() -> void:
	var r := _runner(["--fixtures=none"])
	eq(r[0], 1, "exit code")
	var text: String = r[1]
	check(text.contains("RESULT: FAIL 0 of 0"), "missing RESULT line")


func test_no_filter_runs_every_file() -> void:
	var r := _runner(["--fixtures=filter"])
	eq(r[0], 0, "exit code")
	var text: String = r[1]
	check(text.contains("PASS test_alpha_one.gd test_passes"), "missing alpha line")
	check(text.contains("PASS test_beta_two.gd test_passes"), "missing beta line")
	check(text.contains("RESULT: PASS 2"), "missing RESULT line")
	check(not text.contains("FILTER"), "a FILTER line printed with no filter")


func test_only_runs_the_named_group() -> void:
	var r := _runner(["--fixtures=filter", "--only=test_alpha_"])
	eq(r[0], 0, "exit code")
	var text: String = r[1]
	check(text.contains("PASS test_alpha_one.gd test_passes"), "missing alpha line")
	check(not text.contains("test_beta_two.gd"), "beta ran under --only=test_alpha_")
	check(text.contains("RESULT: PASS 1"), "missing RESULT line")
	check(text.contains("FILTER only=test_alpha_"), "missing FILTER line")


func test_skip_leaves_the_group_out() -> void:
	var r := _runner(["--fixtures=filter", "--skip=test_alpha_"])
	eq(r[0], 0, "exit code")
	var text: String = r[1]
	check(text.contains("PASS test_beta_two.gd test_passes"), "missing beta line")
	check(not text.contains("test_alpha_one.gd"), "alpha ran under --skip=test_alpha_")
	check(text.contains("RESULT: PASS 1"), "missing RESULT line")
	check(text.contains("FILTER skip=test_alpha_"), "missing FILTER line")


func test_only_then_skip_work_together() -> void:
	var r := _runner(["--fixtures=filter", "--only=test_", "--skip=test_beta_"])
	eq(r[0], 0, "exit code")
	var text: String = r[1]
	check(text.contains("PASS test_alpha_one.gd test_passes"), "missing alpha line")
	check(not text.contains("test_beta_two.gd"), "beta ran under --skip=test_beta_")
	check(text.contains("RESULT: PASS 1"), "missing RESULT line")


func test_only_takes_a_list_of_prefixes() -> void:
	var r := _runner(["--fixtures=filter", "--only=test_alpha_,test_beta_"])
	eq(r[0], 0, "exit code")
	var text: String = r[1]
	check(text.contains("PASS test_alpha_one.gd test_passes"), "missing alpha line")
	check(text.contains("PASS test_beta_two.gd test_passes"), "missing beta line")
	check(text.contains("RESULT: PASS 2"), "missing RESULT line")
	check(text.contains("FILTER only=test_alpha_,test_beta_"), "missing FILTER line")


func test_skip_takes_a_list_of_prefixes() -> void:
	var r := _runner(["--fixtures=filter", "--skip=test_alpha_,test_beta_"])
	eq(r[0], 1, "exit code")
	var text: String = r[1]
	check(text.contains("RESULT: FAIL 0 of 0"), "a file of the skip list still ran")


func test_every_prefix_of_a_list_counts() -> void:
	var r := _runner(["--fixtures=filter", "--skip=test_nothing_,test_alpha_"])
	eq(r[0], 0, "exit code")
	var text: String = r[1]
	check(text.contains("PASS test_beta_two.gd test_passes"), "missing beta line")
	check(not text.contains("test_alpha_one.gd"), "the second prefix of --skip was ignored")


## An empty entry must not match every file.
func test_a_trailing_comma_adds_no_prefix() -> void:
	var r := _runner(["--fixtures=filter", "--only=test_alpha_,"])
	eq(r[0], 0, "exit code")
	var text: String = r[1]
	check(text.contains("RESULT: PASS 1"), "want only the alpha file")
	check(not text.contains("test_beta_two.gd"), "beta ran under --only=test_alpha_,")


## tools/newgame-tests.sh reads these lines for its list of the slowest files.
func test_each_file_prints_its_time_once_in_whole_ms() -> void:
	var r := _runner(["--fixtures=filter"])
	var text: String = r[1]
	var line := RegEx.create_from_string("(?m)^TIME (\\S+) \\d+$")
	var files: Array[String] = []
	for found in line.search_all(text):
		files.append(found.get_string(1))
	eq(files, ["test_alpha_one.gd", "test_beta_two.gd"] as Array[String], "one TIME line per file")


func test_a_prefix_matching_nothing_fails() -> void:
	var r := _runner(["--fixtures=filter", "--only=test_nothing_"])
	eq(r[0], 1, "exit code")
	var text: String = r[1]
	check(text.contains("RESULT: FAIL 0 of 0"), "missing RESULT line")
