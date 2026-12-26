## For tests that hold the iPhone's renderer (mobile) to the look the owner approved, Compatibility's (TV and tablet):
## a measure script runs in a real window once in each and prints the mean color of named parts of its pictures.
extends "res://tests/case.gd"

## The brief's limit for a part of the picture, in steps of 255 per channel, at any moment but 2.2 s.
const MOST_STEPS := 12

## One window run per script and renderer, shared by the tests of a file: [exit code, printed line].
static var _runs := {}


## Each part of parts (name -> Rect2i, as the script prints them) is at most MOST_STEPS apart in the two renderers.
func compare_renderers(script: String, parts: Dictionary) -> void:
	if OS.get_name() == "Linux" and OS.get_environment("DISPLAY") + OS.get_environment("WAYLAND_DISPLAY") == "":
		print("SKIP %s: no screen, the two renderers were not compared" % script)
		check(true, "no screen")
		return
	var compat := _measure(script, "gl_compatibility")
	var mobile := _measure(script, "mobile")
	if compat.is_empty() or mobile.is_empty():
		return
	if mobile["renderer"] != "mobile":
		print("SKIP %s: no mobile renderer here, the two renderers were not compared" % script)
		return
	compare_parts(parts, compat, mobile)


## The two runs' colors by part name, as _measure reads them.
func compare_parts(parts: Dictionary, compat: Dictionary, mobile: Dictionary) -> void:
	check(not parts.is_empty(), "no parts to compare")
	# Every part in the one color is a window that drew nothing: two of those match and say nothing.
	var colors := {}
	for part: String in parts:
		colors[compat.get(part, part)] = true
	check(parts.size() < 2 or colors.size() > 1, "every part is %s: the picture is empty" % [colors.keys()])
	for part: String in parts:
		if not (compat.has(part) and mobile.has(part)):
			check(false, "%s was not printed by both runs" % part)
			continue
		var want: PackedStringArray = str(compat[part]).split(",")
		var got: PackedStringArray = str(mobile[part]).split(",")
		var most := 0
		for i in 3:
			most = maxi(most, absi(got[i].to_int() - want[i].to_int()))
		check(most <= MOST_STEPS, "%s: mobile %s, Compatibility %s" % [part, mobile[part], compat[part]])


## The parts' mean colors in a window run of that renderer, by name; "renderer" is the one that really ran.
func _measure(script: String, method: String) -> Dictionary:
	var key := script + " " + method
	if not _runs.has(key):
		var out := []
		var code := OS.execute(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"),
			"--rendering-method", method, "--script", "res://tests/" + script], out, true)
		var found := RegEx.create_from_string("MEASURE_LOOK ([^\\r\\n]+)").search("\n".join(PackedStringArray(out)))
		if found != null:
			print(found.get_string(0))
		_runs[key] = [code, "" if found == null else found.get_string(1)]
	var run: Array = _runs[key]
	eq(run[0], 0, "%s %s window run exit code" % [script, method])
	var line: String = run[1]
	check(line != "", "%s %s window run printed its colors" % [script, method])
	var parts := {}
	for pair in line.split(" ", false):
		parts[pair.get_slice("=", 0)] = pair.get_slice("=", 1)
	return parts
