extends "res://tests/case.gd"
## Planted for test_runner.gd: waits for what never comes.

signal never


func test_that_waits_for_ever() -> void:
	check(true, "fine")
	await never
