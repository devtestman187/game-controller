## The dinosaur's finished model keeps every model's rules (model_case.gd).
extends "res://tests/model_case.gd"

const Dinosaur := preload("res://tools/models/dinosaur.gd")
const FrontView := preload("res://tests/front_view.gd")
## A rib lies this close over the cream it is carved on, at most: its lift of 0.55 and a little for the flat sides.
const ON_CREAM := 0.8
## The dinosaur is long and low, the dragon tall: at the same height its outline is at least this much wider than high.
const LEAST_WIDTH_TO_HEIGHT := 1.25


func _id() -> String:
	return "dinosaur"


func test_from_the_front_its_outline_is_long_and_low() -> void:
	var data := _data()
	if data == null:
		return
	var parts := PackedInt32Array()
	for id in _piece_ids():
		parts.append(data.parts.find(id))
	var view := FrontView.new(data.arrays, parts, 4.0)
	var got := view.width_to_height()
	check(got >= LEAST_WIDTH_TO_HEIGHT, "width to height without the stand: got %.2f, want %.2f or more"
		% [got, LEAST_WIDTH_TO_HEIGHT])


func test_every_rib_lies_on_the_cream_belly_and_clear_of_the_green_skin() -> void:
	var belly := Dinosaur.belly_skin()
	var green := Dinosaur.green_skin()
	var lines := Dinosaur.rib_lines()
	check(lines.size() >= 3, "got %d ribs, want 3 or more" % lines.size())
	var off_cream := 0
	var on_green := 0
	for line in lines:
		for point in line:
			off_cream += 1 if belly.far(point) > ON_CREAM else 0
			# 0.45 is the rib's own radius: nearer than that it sinks into the green.
			on_green += 1 if green.far(point) < 0.45 else 0
	check(off_cream == 0, "got %d rib points off the cream, want 0" % off_cream)
	check(on_green == 0, "got %d rib points in the green skin, want 0" % on_green)
