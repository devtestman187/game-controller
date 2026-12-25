## The fish's finished model keeps every model's rules (model_case.gd).
extends "res://tests/model_case.gd"

const Fish := preload("res://tools/models/fish.gd")
## A scale is anchored on the skin itself, at most this far off it.
const ON_SKIN := 0.1
## A gill line's middle lies out of the skin, but by no more than this: farther and it would hang in the air.
const GILL_OFF := 1.1


func _id() -> String:
	return "fish"


func test_every_scale_is_anchored_on_the_skin() -> void:
	var skin := Fish.whole_skin()
	var spots := Fish.scale_spots()
	# Five scales on each of the two flanks.
	eq(spots.size(), 10, "scales")
	var off := 0
	for spot in spots:
		off += int(absf(skin.far(spot.origin)) > ON_SKIN)
	check(off == 0, "got %d scales off the skin, want 0" % off)


func test_the_gill_lines_lie_just_over_the_skin() -> void:
	var skin := Fish.whole_skin()
	var lines := Fish.gill_lines()
	eq(lines.size(), 2, "gill lines, one on each flank")
	var off := 0
	for line in lines:
		for point in line:
			var far := skin.far(point)
			off += int(far <= 0.0 or far > GILL_OFF)
	check(off == 0, "got %d gill points in the skin or hanging over it, want 0" % off)
