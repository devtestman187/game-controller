## The dinosaur's finished model keeps every model's rules (model_case.gd), and looks glad, calm and long.
extends "res://tests/model_case.gd"

const Dinosaur := preload("res://tools/models/dinosaur.gd")
const Face := preload("res://tools/models/dinosaur_face.gd")
const FrontView := preload("res://tests/front_view.gd")
## A rib lies this close over the cream it is carved on, at most: its lift of 0.55 and a little for the flat sides.
const ON_CREAM := 0.8
## The dinosaur is long and low: its outline was 1.37 times wider than high before its tail grew (measured then), and
## stays at least that.
const LEAST_WIDTH_TO_HEIGHT := 1.37
## The eye's middle is read this far out of the pupil's radius: its rim is left out, where two colors share a cell.
const PUPIL_INSIDE := 0.85
## The mouth's corner stands this far above the lowest point of the smile, or more (a sixth of the head's height of 17).
const LEAST_CORNER_RISE := 3.0
## The body's egg is 9.2 up and down around a middle 19.3 high (10.1 to 28.5); its lower third ends at 10.1 + 18.4 / 3.
const LOWER_THIRD_TOP := 16.2
## The flank: the body between the hind and the front legs' hips, seen from the front.
const FLANK := Vector2(-9.0, 4.0)
## The tail's tip reaches at least this far back, and the stand's room ends at -40 (dinosaur.gd's bounds).
const TAIL_BACK := -39.0
const ROOM_END := -40.0
## A tip is thin: this far in from its end it is no higher than this.
const TIP_PROBE := 3.0
const TIP_HIGH := 2.6

static var _front: FrontView


func _id() -> String:
	return "dinosaur"


## The toy without its stand, seen from the front, made once for the tests here, which only read it. From the saved
## arrays: that they are a fresh build's is a test of model_case.gd.
func _front_view() -> FrontView:
	if _front == null:
		var data := _data()
		var parts := PackedInt32Array()
		for id in _piece_ids():
			parts.append(data.parts.find(id))
		_front = FrontView.new(data.arrays, parts, 6.0)
	return _front


func test_from_the_front_its_outline_is_long_and_low() -> void:
	var got := _front_view().width_to_height()
	check(got >= LEAST_WIDTH_TO_HEIGHT, "width to height without the stand: got %.2f, want %.2f or more"
		% [got, LEAST_WIDTH_TO_HEIGHT])


func test_no_lid_covers_any_of_the_pupil() -> void:
	var view := _front_view()
	# Side -1 is the eye the front view sees.
	var place := Face.eye_place(Dinosaur.green_skin(), -1.0)
	var covered := 0
	var looked := 0
	for x in range(-10, 11):
		for y in range(-10, 11):
			var off := Vector2(x, y) / 10.0
			if off.length() > 1.0:
				continue
			var at := Face.PUPIL_AT + off * Face.PUPIL_RADIUS * PUPIL_INSIDE
			var spot := place * Vector3(at.x, at.y, Face.PUPIL_FRONT)
			var color := view.at(Vector2(spot.x, spot.y))
			# The pupil or its own cut edge, a little lighter; a lid is green, the eye's white is bright.
			var dark := color.r < 0.35 and color.g < 0.3 and color.b < 0.4
			var glint := color.r > 0.9 and color.g > 0.9 and color.b > 0.9
			looked += 1
			covered += 0 if dark or glint else 1
	check(covered == 0, "got %d of %d points of the pupil covered, want 0" % [covered, looked])


func test_the_smile_goes_up_clearly_at_its_corner() -> void:
	var line := Face.smile_line()
	var lowest := INF
	for spot in line:
		lowest = minf(lowest, spot.y)
	# The line ends at the corner of the mouth.
	var rise := line[line.size() - 1].y - lowest
	check(rise >= LEAST_CORNER_RISE, "got the corner %.2f above the lowest point, want %.2f or more"
		% [rise, LEAST_CORNER_RISE])


func test_the_cream_belly_shows_only_from_below() -> void:
	var view := _front_view()
	var high := 0
	var low := 0
	for across in int((FLANK.y - FLANK.x) * 4.0) + 1:
		for up in range(40, 200):
			var at := Vector2(FLANK.x + across * 0.25, up * 0.15)
			var color := view.at(at)
			# Cream and its darker ribs: red well over blue, and not as dark as the nest or as gray as a claw.
			if color.a > 0.0 and color.r > 0.65 and color.g > 0.55 and color.b > 0.4 and color.r - color.b > 0.15:
				high += int(at.y > LOWER_THIRD_TOP)
				low += int(at.y <= LOWER_THIRD_TOP)
	check(high == 0, "got %d cream cells above the body's lower third on the flank, want 0" % high)
	check(low > 0, "got no cream under the body, want a strip")


func test_the_belly_strip_runs_from_the_throat_to_the_tail() -> void:
	# Under the tail's first stretch, behind the body.
	var got := Dinosaur.belly_skin().far(Vector3(-18.0, 14.4, 0.0))
	check(got < 0.0, "got %.2f outside the belly under the tail, want inside (below 0)" % got)


func test_the_tail_is_long_with_a_thin_tip_inside_the_stands_room() -> void:
	var view := _front_view()
	check(view.low.x <= TAIL_BACK and view.low.x >= ROOM_END,
		"got the tail's end at %.2f, want between %.1f and %.1f" % [view.low.x, ROOM_END, TAIL_BACK])
	var column := int(TIP_PROBE * view.fine)
	var covered := 0
	for y in view.cells.y:
		covered += int(view.seen(column, y))
	var tall := covered / view.fine
	check(tall > 0.0 and tall <= TIP_HIGH, "got the tail %.2f high %.1f in from its end, want at most %.1f"
		% [tall, TIP_PROBE, TIP_HIGH])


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


func test_two_plates_next_to_each_other_never_share_a_flat_front() -> void:
	var places := Dinosaur.plate_places(Dinosaur.green_skin())
	for i in range(1, places.size()):
		var apart := absf(places[i].origin.z - places[i - 1].origin.z)
		check(apart >= 1.0, "plate %d and the one before: fronts got %.2f apart, want 1.0 or more" % [i, apart])
