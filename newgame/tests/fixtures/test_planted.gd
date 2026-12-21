extends "res://tests/case.gd"
## Planted for test_runner.gd: run only with --fixtures.


func test_that_passes() -> void:
	check(true, "fine")


func test_that_fails() -> void:
	eq(1, 2, "planted")


func test_that_hits_an_error() -> void:
	check(true, "before the error")
	var nothing: Object = null
	nothing.get_class()


func test_that_checks_nothing() -> void:
	pass
