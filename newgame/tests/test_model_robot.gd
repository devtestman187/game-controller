## The robot's finished model keeps every model's rules (model_case.gd), and its eyes are camera lenses.
extends "res://tests/model_case.gd"

const FrontView := preload("res://tests/front_view.gd")
const EYES: Array[String] = ["eye left", "eye right"]
## Cells to a model unit: a notch is then some ten cells.
const PER_UNIT := 12.0
## The aperture of a toy camera has this many blades, so its opening has this many corners.
const FEWEST_BLADES := 6
const MOST_BLADES := 8
## How much a corner stands out against a side: a hexagon's sixth harmonic is 0.035 of its radius, a circle's 0.
const LEAST_CORNER := 0.015
## A barrel stands out of the head, whose face is at z = 8.
const LEAST_FRONT := 12.0
## Small notches round the outer ring: at least this many.
const LEAST_NOTCHES := 8
const DIRECTIONS := 180


func _id() -> String:
	return "robot"


static func _glass(c: Color) -> bool:
	return c.a > 0.0 and c.b > c.r + 0.12 and c.b > c.g + 0.12


static func _yellow(c: Color) -> bool:
	return c.a > 0.0 and c.r > 0.7 and c.g > 0.5 and c.b < 0.4


func _eye_view(data: ModelData, id: String) -> FrontView:
	return FrontView.new(data.arrays, PackedInt32Array([data.parts.find(id)]), PER_UNIT)


## The middle of all glass cells.
func _middle(view: FrontView) -> Vector2:
	var sum := Vector2.ZERO
	var count := 0
	for y in view.cells.y:
		for x in view.cells.x:
			var at := view.low + Vector2(x + 0.5, y + 0.5) / view.fine
			if _glass(view.at(at)):
				sum += at
				count += 1
	return sum / maxi(count, 1)


## Going inward along "way" from outside: the distance from the middle where the glass begins.
func _glass_edge(view: FrontView, middle: Vector2, way: Vector2) -> float:
	var far := 9.0
	var passed := false
	while far > 0.0:
		var c := view.at(middle + way * far)
		# The yellow ring is passed first; glass outside it would not be the aperture's.
		passed = passed or _yellow(c)
		if passed and _glass(c):
			return far
		far -= 0.5 / view.fine
	return 0.0


## The strongest harmonic of the glass edge's radius: (corners, strength as a share of the mean radius).
func _corners_of(edges: PackedFloat32Array, mean: float) -> Vector2:
	var out := Vector2.ZERO
	for n in range(3, 13):
		var sum := Vector2.ZERO
		for i in edges.size():
			sum += Vector2.from_angle(TAU * i * n / edges.size()) * edges[i]
		var share := sum.length() * 2.0 / edges.size() / maxf(mean, 0.01)
		if share > out.y:
			out = Vector2(n, share)
	return out


func test_each_eyes_glass_is_a_polygon_of_blades_not_a_round_pupil() -> void:
	var data := _data()
	if data == null:
		return
	for id in EYES:
		var view := _eye_view(data, id)
		var middle := _middle(view)
		check(_glass(view.at(middle)), "%s: middle color got %s, want blue glass" % [id, view.at(middle)])
		var edges := PackedFloat32Array()
		var mean := 0.0
		for i in DIRECTIONS:
			edges.append(_glass_edge(view, middle, Vector2.from_angle(TAU * i / DIRECTIONS)))
			mean += edges[i] / DIRECTIONS
		var found := _corners_of(edges, mean)
		check(mean > 1.0, "%s: glass radius got %.2f, want over 1" % [id, mean])
		check(found.x >= FEWEST_BLADES and found.x <= MOST_BLADES and found.y >= LEAST_CORNER,
			"%s: opening got %d corners at strength %.3f, want %d to %d at %.3f or more" % [id, int(found.x), found.y,
				FEWEST_BLADES, MOST_BLADES, LEAST_CORNER])


## The radius of the largest circle round the middle that stays on the eye.
func _rim(view: FrontView, middle: Vector2) -> float:
	var out := 9.0
	for i in DIRECTIONS:
		var way := Vector2.from_angle(TAU * i / DIRECTIONS)
		var far := 9.0
		while far > 0.0 and view.at(middle + way * far).a == 0.0:
			far -= 0.5 / view.fine
		out = minf(out, far)
	return out


## How often a circle round the middle goes from light to dark, or 0 when it leaves the eye.
func _notches_at(view: FrontView, middle: Vector2, reach: float) -> int:
	var changes := 0
	var light := view.at(middle + Vector2(reach, 0.0)).get_luminance() > 0.45
	for i in range(1, DIRECTIONS * 2 + 1):
		var c := view.at(middle + Vector2.from_angle(TAU * i / (DIRECTIONS * 2)) * reach)
		if c.a == 0.0:
			return 0
		var now := c.get_luminance() > 0.45
		changes += int(now != light)
		light = now
	return int(changes / 2.0)


func test_each_eye_is_a_barrel_with_a_yellow_ring_and_a_notched_outer_ring() -> void:
	var data := _data()
	if data == null:
		return
	for id in EYES:
		var view := _eye_view(data, id)
		var middle := _middle(view)
		check(view.front() >= LEAST_FRONT, "%s: reaches z %.1f, want %.1f or more" % [id, view.front(), LEAST_FRONT])
		var rings := 0
		for i in DIRECTIONS:
			var way := Vector2.from_angle(TAU * i / DIRECTIONS)
			var far := 0.0
			while far < 9.0 and not _yellow(view.at(middle + way * far)):
				far += 0.5 / view.fine
			rings += int(far < 9.0)
		check(rings == DIRECTIONS, "%s: yellow ring got in %d directions, want all %d" % [id, rings, DIRECTIONS])
		# Somewhere in the rim's outer tenth a circle crosses light metal and dark notches by turns. Further in, the
		# edges between two rings could pass for notches.
		# The rim is round about the eye's outline, not the glass, which stands further out and looks aside.
		var centre := view.low + Vector2(view.cells) / view.fine / 2.0
		var rim := _rim(view, centre)
		var best := 0
		for step in 7:
			best = maxi(best, _notches_at(view, centre, rim * (0.91 + step * 0.01)))
		check(best >= LEAST_NOTCHES, "%s: notches on a circle got %d, want %d or more" % [id, best, LEAST_NOTCHES])
