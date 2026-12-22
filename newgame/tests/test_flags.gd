extends "res://tests/case.gd"


const Flags := preload("res://scripts/flags.gd")


func _parse(args: Array) -> Flags:
	return Flags.parse(PackedStringArray(args))


func test_defaults() -> void:
	var f := _parse([])
	eq(f.scene, "", "scene")
	eq(f.seconds, 300, "seconds")
	eq(f.quit, false, "quit")
	eq(f.scale, 1.0, "scale")
	eq(f.msaa, 2, "msaa")
	eq(f.work_ms, 4, "work_ms")
	eq(f.shadows, true, "shadows")
	eq(f.errors.size(), 0, "errors")


func test_all_values() -> void:
	var f := _parse(["--scene=speed", "--seconds=60", "--quit", "--scale=0.75", "--msaa=4", "--work-ms=0",
		"--shadows=0"])
	eq(f.scene, "speed", "scene")
	eq(f.seconds, 60, "seconds")
	eq(f.quit, true, "quit")
	eq(f.scale, 0.75, "scale")
	eq(f.msaa, 4, "msaa")
	eq(f.work_ms, 0, "work_ms")
	eq(f.shadows, false, "shadows")
	eq(f.errors.size(), 0, "errors")


func test_trial_is_off_unless_named_without_a_value() -> void:
	eq(_parse([]).trial, false, "default")
	eq(_parse(["--trial"]).trial, true, "named")
	eq(_parse(["--trial"]).errors.size(), 0, "errors")
	var f := _parse(["--trial=1"])
	eq([f.trial, f.errors.size()], [false, 1], "with a value")


func test_rules_is_empty_unless_it_names_rally() -> void:
	eq(_parse([]).get("rules"), "", "default")
	eq(_parse(["--rules=rally"]).get("rules"), "rally", "rally")
	eq(_parse(["--rules=rally"]).errors.size(), 0, "errors for rally")
	for a: String in ["--rules=", "--rules=chess", "--rules"]:
		var f := _parse([a])
		eq(f.errors.size(), 1, "errors for " + a)
		eq(f.get("rules"), "", "value for " + a)


func test_bad_values_keep_defaults_and_are_logged() -> void:
	var bad := ["--seconds=0", "--seconds=abc", "--scale=0.4", "--scale=1.5", "--scale=x", "--msaa=3",
		"--work-ms=-1", "--shadows=2", "--scene=", "--quit=1", "--nonsense=1", "stray"]
	for a: String in bad:
		var f := _parse([a])
		eq(f.errors.size(), 1, "errors for " + a)
		eq([f.scene, f.seconds, f.quit, f.scale, f.msaa, f.work_ms, f.shadows],
			["", 300, false, 1.0, 2, 4, true], "values for " + a)
