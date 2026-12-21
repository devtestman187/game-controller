extends "res://tests/case.gd"


func _runner(flag: String) -> Array:
	var out := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path",
		ProjectSettings.globalize_path("res://"), "--script", "res://tests/run.gd", "--", flag], out, true)
	return [code, "\n".join(PackedStringArray(out)).replace("\r", "")]


func test_planted_failures_end_with_1() -> void:
	var r := _runner("--fixtures")
	eq(r[0], 1, "exit code")
	var text: String = r[1]
	for line: String in ["PASS test_planted.gd test_that_passes", "FAIL test_planted.gd test_that_fails",
			"FAIL test_planted.gd test_that_hits_an_error", "FAIL test_planted.gd test_that_checks_nothing",
			"FAIL test_planted_broken.gd: script failed to load", "FAIL test_planted_empty.gd: no tests in file",
			"RESULT: FAIL 5 of 6"]:
		check(text.contains(line), "missing line: " + line)


func test_a_run_with_no_tests_fails() -> void:
	var r := _runner("--fixtures=none")
	eq(r[0], 1, "exit code")
	var text: String = r[1]
	check(text.contains("RESULT: FAIL 0 of 0"), "missing RESULT line")
