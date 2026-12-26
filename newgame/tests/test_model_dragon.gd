## The dragon's finished model keeps every model's rules (model_case.gd).
extends "res://tests/model_case.gd"

const Dragon := preload("res://tools/models/dragon.gd")
const FrontView := preload("res://tests/front_view.gd")
## A rib lies this close over the cream it is carved on, at most: its lift of 0.55 and a little for the flat sides.
const ON_CREAM := 0.8
## The dragon rears up and the dinosaur is long and low: its outline is at most this much wider than high.
const MOST_WIDTH_TO_HEIGHT := 1.0


func _id() -> String:
	return "dragon"


func test_from_the_front_its_outline_is_tall_and_wide_at_the_top() -> void:
	var data := _data()
	if data == null:
		return
	var parts := PackedInt32Array()
	for id in _piece_ids():
		parts.append(data.parts.find(id))
	var view := FrontView.new(data.arrays, parts, 4.0)
	var got := view.width_to_height()
	check(got <= MOST_WIDTH_TO_HEIGHT, "width to height without the stand: got %.2f, want %.2f or less"
		% [got, MOST_WIDTH_TO_HEIGHT])
	var top := view.widest(0.5, 1.0)
	var foot := view.widest(0.0, 0.5)
	check(top > foot, "widest in the upper half: got %.1f, want more than the lower half's %.1f" % [top, foot])


func test_every_rib_lies_on_the_cream_belly_and_clear_of_the_blue_skin() -> void:
	var belly := Dragon.belly_skin()
	var blue := Dragon.blue_skin()
	var lines := Dragon.rib_lines()
	check(lines.size() >= 3, "got %d ribs, want 3 or more" % lines.size())
	var off_cream := 0
	var on_blue := 0
	for line in lines:
		for point in line:
			off_cream += 1 if belly.far(point) > ON_CREAM else 0
			# 0.45 is the rib's own radius: nearer than that it sinks into the blue.
			on_blue += 1 if blue.far(point) < 0.45 else 0
	check(off_cream == 0, "got %d rib points off the cream, want 0" % off_cream)
	check(on_blue == 0, "got %d rib points in the blue skin, want 0" % on_blue)
