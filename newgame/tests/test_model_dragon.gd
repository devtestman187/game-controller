## The dragon's finished model keeps every model's rules (model_case.gd).
extends "res://tests/model_case.gd"

const Dragon := preload("res://tools/models/dragon.gd")
## A rib lies this close over the cream it is carved on, at most: its lift of 0.55 and a little for the flat sides.
const ON_CREAM := 0.8


func _id() -> String:
	return "dragon"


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
