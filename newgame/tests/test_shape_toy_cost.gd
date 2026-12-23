## What the toy's shader does for every pixel. The TV's graphics chip has to fill the windmill twice (with shadows the
## sun is a second pass), so powers and loops are worked out at the corners and only handed over.
extends "res://tests/case.gd"

const SHADER_FILE := "res://scripts/shape/models/toy.gdshader"


## The body of a shader function, without comments.
func _body(name: String) -> String:
	var code := ""
	for line in FileAccess.get_file_as_string(SHADER_FILE).split("\n"):
		code += line.get_slice("//", 0) + "\n"
	var from := code.find("void %s()" % name)
	if from < 0:
		return ""
	var to := code.find("\n}", from)
	return code.substr(from, to - from)


func test_the_pixel_stages_have_no_power_and_no_loop() -> void:
	for name: String in ["fragment", "light"]:
		var body := _body(name)
		check(body != "", "%s() is there" % name)
		check(not body.contains("pow("), "%s() has no pow" % name)
		check(RegEx.create_from_string("\\b(for|while)\\b").search(body) == null, "%s() has no loop" % name)


func test_the_fragment_stage_only_hands_over_what_the_corners_worked_out() -> void:
	var body := _body("fragment")
	for word: String in ["burst_", "own_", "window_", "dusk_lift", "MATRIX"]:
		check(not body.contains(word), "fragment() does not use %s" % word)
