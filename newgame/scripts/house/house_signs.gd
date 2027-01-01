## The writings of all houses, one size for all, none over a prize, a floor's stars, another writing or the flat button.
## Where name and count fit on the foundation beside each other they stand there; else the foundation carries the star
## and count and each name stands below, under its own house (house_names.gd). A page whose houses stand right on its
## own button (the lobby) has no room under them, and there the writings stack up over the foundations.
extends Control

const Writing := preload("res://scripts/house/house_writing.gd")
const Names := preload("res://scripts/house/house_names.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Style := preload("res://scripts/style.gd")

## Text sizes in px of a picture SCREEN_HIGH_PX high; players are as young as 6. TEXT_MOST_PX is what a name gets
## when it has room, TEXT_LEAST_PX the least it shrinks to and still stands centered under its house: 2.5% of the
## height, the least text on a TV or tablet.
const TEXT_LEAST_PX := 27
const TEXT_MOST_PX := 40
const SCREEN_HIGH_PX := Layout.SCREEN_HIGH_PX
## A picture under this high is a phone's: the text is never under this many px there, the size a name had on a phone
## before the houses.
const PHONE_UNDER_PX := 600.0
const PHONE_LEAST_PX := 17
## The text's size as a share of the foundation's front as seen, for the writings stacked over it.
const FOUNDATION_SHARE := 0.75
## Before the first game only the name and the tick stand there: they fill the foundation, up to this size.
const UNPLAYED_SHARE := 1.0
const TEXT_UNPLAYED_PX := 60
## Room kept between two neighbors and to the picture's edges.
const APART_PX := 8.0

## What the page keeps free at the left (x) and right (y).
var sides := Vector2.ZERO
## How often the writings were placed: it stays while nothing changes.
var writes := 0

## A foundation's width as seen; no writing over one is wider, unless its name at the least size already is.
var _foundation := 0.0


func writing_of(index: int) -> Writing:
	return get_node_or_null("Writing%d" % index) as Writing


## make() as steps. Before the first writing of all, the fonts are read in a step of their own.
func make_steps(index: int, lot: ViewLot) -> Array[Step]:
	var out: Array[Step] = []
	if get_child_count() == 0:
		out.append(Step.new("fonts", func() -> void:
			Style.title_font()
			Style.number_font()))
	out.append(Step.new("sign", make.bind(index, lot)))
	return out


## Makes a lot's writing ahead, unseen until place() puts it somewhere, so that no one step makes them all.
func make(index: int, lot: ViewLot) -> void:
	if writing_of(index) != null:
		return
	var made := Writing.new()
	made.name = "Writing%d" % index
	made.visible = false
	add_child(made)
	made.say(lot)


## `feet` and `tops` are the foundation's foot and top as seen, one for each of `lots`, and `wide` its width; a free
## lot's are not read. `low` is the lowest a writing may reach, 0 where the houses stand on the page's own button.
func place(lots: Array[ViewLot], feet: Array[Vector2], tops: Array[Vector2], wide: float, low: float) -> void:
	var taken := _say(lots)
	_foundation = wide
	writes += 1
	if taken.is_empty():
		return
	var screen := get_viewport_rect().size
	var s := screen.y / SCREEN_HIGH_PX
	var least := PHONE_LEAST_PX if screen.y < PHONE_UNDER_PX else ceili(TEXT_LEAST_PX * s)
	var most := maxi(least, ceili(TEXT_MOST_PX * s))
	for i in taken:
		writing_of(i).visible = true
		writing_of(i).most_wide = wide
	if low - feet[taken[0]].y < Names.line(least):
		var unplayed := lots[taken[0]].unplayed
		var biggest := maxi(most, ceili(TEXT_UNPLAYED_PX * s)) if unplayed else most
		_stack(taken, feet, tops, Vector2i(least, biggest), UNPLAYED_SHARE if unplayed else FOUNDATION_SHARE)
	elif not _beside(taken, feet, tops, Vector2(wide, most)):
		var names := Names.new()
		names.gap = APART_PX * s
		names.span = _span(screen, s)
		names.sizes = Vector2i(least, most)
		names.low = low
		names.place(_writings(taken), _picked(feet, taken), _picked(tops, taken))


# Where the names may stand, left and right: inside the picture, what the page keeps free and left of the button.
func _span(screen: Vector2, s: float) -> Vector2:
	var safe := Rect2(sides.x, 0, screen.x - sides.x - sides.y, screen.y)
	var right := minf(safe.end.x, Layout.reserved(screen, safe)[1].position.x)
	return Vector2(sides.x + APART_PX * s, right - APART_PX * s)


# Name and count in one row on each foundation, `room.x` wide, in text of `room.y` px; false, and nothing moved, when
# any one does not fit there.
func _beside(taken: Array[int], feet: Array[Vector2], tops: Array[Vector2], room: Vector2) -> bool:
	var px := int(room.y)
	for i in taken:
		var need := writing_of(i).row_size(px)
		if need.x > room.x or need.y > feet[i].y - tops[i].y:
			return false
	for i in taken:
		var one := writing_of(i)
		one.arrange(px, false)
		var middle := (feet[i].y + tops[i].y) * 0.5
		one.position = Vector2(roundf(feet[i].x - one.size.x * 0.5), roundf(middle - one.size.y * 0.5))
	return true


# Over each foundation and never under it: where neighbors are too close for long names, the count goes under the name
# and every other writing stands higher. `sizes` is the least and the most text size.
func _stack(taken: Array[int], feet: Array[Vector2], tops: Array[Vector2], sizes: Vector2i, share: float) -> void:
	var screen := get_viewport_rect().size
	var s := screen.y / SCREEN_HIGH_PX
	var slot := screen.x
	var high := screen.y
	# Between taken lots: a free one has no house of its own once the party has played.
	for at in taken.size():
		if at > 0:
			slot = minf(slot, (feet[taken[at]].x - feet[taken[at - 1]].x) / (taken[at] - taken[at - 1]))
		high = minf(high, feet[taken[at]].y - tops[taken[at]].y)
	var px := clampi(roundi(high * share), sizes.x, sizes.y)
	var room := minf(slot - APART_PX * s, _foundation)
	# Long names first make all text smaller, down to the least; then they stand at two heights.
	while px > sizes.x and _widest_name(taken, px) > room:
		px -= 1
	var staggered := _widest_name(taken, px) > room
	var span := Vector2(sides.x + APART_PX * s, screen.x - sides.y - APART_PX * s)
	var two_rows := staggered or taken.any(func(i: int) -> bool: return writing_of(i).row_size(px).x > room)
	# Each may fit its own slot and still not all of them side by side between the page's sides.
	two_rows = two_rows or _all_wide(taken, px, APART_PX * s) > span.y - span.x
	var rows: Array[Array] = [[], []]
	for i in taken:
		var one := writing_of(i)
		one.arrange(px, two_rows)
		var up := one.size.y if staggered and i % 2 == 1 else 0.0
		one.position.y = floorf(minf(feet[i].y, screen.y) - up - one.size.y)
		rows[1 if up > 0.0 else 0].append(i)
	for row in rows:
		_spread(row, feet, span, APART_PX * s)


# The writings of one height, left to right.
func _spread(row: Array, feet: Array[Vector2], span: Vector2, gap: float) -> void:
	var centers: Array[float] = []
	var widths: Array[float] = []
	for i: int in row:
		centers.append(feet[i].x)
		widths.append(writing_of(i).size.x)
	var lefts := Names.spread(centers, widths, span, gap)
	for at in row.size():
		writing_of(row[at]).position.x = lefts[at]


# A writing for every taken lot and none for a free one or past the row's end; the taken lots' places.
func _say(lots: Array[ViewLot]) -> Array[int]:
	var taken: Array[int] = []
	for i in Layout.HOUSES_MOST:
		var old := writing_of(i)
		if i >= lots.size() or lots[i].free:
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


func _writings(taken: Array[int]) -> Array[Writing]:
	var out: Array[Writing] = []
	for i in taken:
		out.append(writing_of(i))
	return out


static func _picked(points: Array[Vector2], taken: Array[int]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in taken:
		out.append(points[i])
	return out


func _all_wide(taken: Array[int], px: int, gap: float) -> float:
	var out := gap * (taken.size() - 1)
	for i in taken:
		out += writing_of(i).row_size(px).x
	return out


func _widest_name(taken: Array[int], px: int) -> float:
	var out := 0.0
	for i in taken:
		out = maxf(out, writing_of(i).name_wide(px))
	return out
