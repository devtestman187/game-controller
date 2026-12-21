## Base of the Rally test files: the shared checks plus a numeric one with got and want.
extends "res://tests/case.gd"


## Passes when got is within tolerance of want.
func near(got: float, want: float, tolerance: float, what: String) -> void:
	check(absf(got - want) <= tolerance, "%s: got %s, want %s" % [what, got, want])
