extends "res://tests/case.gd"
## Planted for test_runner.gd: holds the pictures up past the run's limit, and the next test must not run.


func test_that_blocks() -> void:
	OS.delay_msec(2500)
	check(true, "fine")


func test_that_comes_after() -> void:
	check(true, "fine")
