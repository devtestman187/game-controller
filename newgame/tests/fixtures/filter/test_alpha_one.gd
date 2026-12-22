extends "res://tests/case.gd"
## Planted for test_runner.gd: the --only and --skip filter tests (run with --fixtures=filter).


func test_passes() -> void:
	check(true, "fine")
