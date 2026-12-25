## The writings of all houses, one size for all, each over its own foundation as the camera sees it and never under
## it, so that none reaches the button or leaves the picture. Where neighbors are too close for long names, the count
## goes under the name and every other writing stands higher.
extends Control

const Writing := preload("res://scripts/house/house_writing.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")

## Text sizes in px of a picture SCREEN_HIGH_PX high; players are as young as 6.
const TEXT_LEAST_PX := 24
const TEXT_MOST_PX := 40
const SCREEN_HIGH_PX := 1080.0
## A picture under this high is a phone's: the text is never under this many px there, the size a name had on a phone
## before the houses.
const PHONE_UNDER_PX := 600.0
const PHONE_LEAST_PX := 17
## The text's size as a share of the foundation's front as seen.
const FOUNDATION_SHARE := 0.75
## Room kept between two neighbors and to the picture's edges.
const APART_PX := 8.0

## What the page keeps free at the left (x) and right (y).
var sides := Vector2.ZERO
## How often the writings were placed: it stays while nothing changes.
var writes := 0


func writing_of(index: int) -> Writing:
	return get_node_or_null("Writing%d" % index) as Writing


## Makes a lot's writing ahead, unseen until place() puts it somewhere, so that no one step makes them all.
func make(index: int, lot: ViewLot) -> void:
	if writing_of(index) != null:
		return
	var made := Writing.new()
	made.name = "Writing%d" % index
	made.visible = false
	add_child(made)
	made.say(lot)


## `feet` and `tops` are the foundation's foot and top as seen, one for each of `lots`; a free lot's are not read.
func place(lots: Array[ViewLot], feet: Array[Vector2], tops: Array[Vector2]) -> void:
	var screen := get_viewport_rect().size
	var s := screen.y / SCREEN_HIGH_PX
	var slot := screen.x
	var high := screen.y
	for i in lots.size():
		if i > 0:
			slot = minf(slot, feet[i].x - feet[i - 1].x)
		high = minf(high, feet[i].y - tops[i].y)
	var taken := _say(lots)
	var least := PHONE_LEAST_PX if screen.y < PHONE_UNDER_PX else ceili(TEXT_LEAST_PX * s)
	var px := clampi(roundi(high * FOUNDATION_SHARE), least, maxi(least, ceili(TEXT_MOST_PX * s)))
	var room := slot - APART_PX * s
	# Long names first make all text smaller, down to the least; then they stand at two heights.
	while px > least and _widest_name(taken, px) > room:
		px -= 1
	var staggered := _widest_name(taken, px) > room
	# Where the writings stand, left and right: inside the picture and what the page keeps free.
	var span := Vector2(sides.x + APART_PX * s, screen.x - sides.y - APART_PX * s)
	var two_rows := staggered or taken.any(func(i: int) -> bool: return writing_of(i).row_wide(px) > room)
	# Each may fit its own slot and still not all of them side by side between the page's sides.
	two_rows = two_rows or _all_wide(taken, px, APART_PX * s) > span.y - span.x
	var heights: Array[Array] = [[], []]
	for i in taken:
		var one := writing_of(i)
		one.visible = true
		one.arrange(px, two_rows)
		var up := one.size.y if staggered and i % 2 == 1 else 0.0
		one.position.y = floorf(minf(feet[i].y, screen.y) - up - one.size.y)
		heights[1 if up > 0.0 else 0].append(i)
	for row in heights:
		_spread(row, feet, span, APART_PX * s)
	writes += 1


# A writing for every taken lot and none for a free one; the taken lots' places.
func _say(lots: Array[ViewLot]) -> Array[int]:
	var taken: Array[int] = []
	for i in lots.size():
		var old := writing_of(i)
		if lots[i].free:
			if old != null:
				remove_child(old)
				old.free()
			continue
		if old == null:
			old = Writing.new()
			old.name = "Writing%d" % i
			add_child(old)
		old.say(lots[i])
		taken.append(i)
	return taken


func _all_wide(taken: Array[int], px: int, gap: float) -> float:
	var out := gap * (taken.size() - 1)
	for i in taken:
		out += writing_of(i).row_wide(px)
	return out


# The writings of one height, left to right: each at its house, but clear of its neighbor and inside `span`.
func _spread(row: Array, feet: Array[Vector2], span: Vector2, gap: float) -> void:
	var from := span.x
	for i: int in row:
		var one := writing_of(i)
		one.position.x = roundf(maxf(feet[i].x - one.size.x * 0.5, from))
		from = one.position.x + one.size.x + gap
	var to := span.y
	for at in range(row.size() - 1, -1, -1):
		var one := writing_of(row[at])
		one.position.x = floorf(minf(one.position.x, to - one.size.x))
		to = one.position.x - gap


func _widest_name(taken: Array[int], px: int) -> float:
	var out := 0.0
	for i in taken:
		out = maxf(out, writing_of(i).name_wide(px))
	return out
