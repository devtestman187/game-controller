## A comparison of the two renderers that looked at nothing has to fail, or a measure gone empty passes for a match.
extends "res://tests/case.gd"

const Looks := preload("res://tests/looks_case.gd")
const Look := preload("res://tests/look_parts.gd")


## The failures a comparison of these two runs records.
func _faults(parts: Dictionary, compat: Dictionary, mobile: Dictionary) -> Array[String]:
	var looks := Looks.new()
	looks.compare_parts(parts, compat, mobile)
	return looks.failures


func test_two_runs_of_the_same_parts_match() -> void:
	var run := {"roof": "130,35,32", "sky": "29,38,87"}
	eq(_faults({"roof": null, "sky": null}, run, run), [] as Array[String], "faults")


func test_no_parts_to_compare_is_a_failure() -> void:
	check(not _faults({}, {"sky": "29,38,87"}, {"sky": "29,38,87"}).is_empty(), "no parts passed")


## A window that drew nothing gives every part the one clear color in both renderers.
func test_a_picture_of_one_color_is_a_failure() -> void:
	var run := {"roof": "0,0,0", "sky": "0,0,0"}
	check(not _faults({"roof": null, "sky": null}, run, run).is_empty(), "an empty picture passed")


## A box with no area, or one past the picture's edge, samples nothing: it is left out of the line.
func test_a_box_that_samples_nothing_is_not_printed() -> void:
	var picture := Image.create(10, 10, false, Image.FORMAT_RGB8)
	picture.fill(Color(1, 0, 0))
	eq(Look.line(picture, {"in": Rect2i(2, 2, 4, 4), "flat": Rect2i(2, 2, 0, 4)}), " in=255,0,0", "no area")
	eq(Look.line(picture, {"past": Rect2i(8, 8, 4, 4), "in": Rect2i(0, 0, 10, 10)}), " in=255,0,0", "past the edge")
