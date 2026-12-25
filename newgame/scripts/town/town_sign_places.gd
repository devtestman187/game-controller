## Where the flat signs stand on the screen: numbers only. Cards go in one row, or every other one in a second row
## below; the small signs move up until they cover nothing.
extends RefCounted

## Kept between a sign and the screen's edge, and between two signs.
const GAP_PX := 3.0
## A step sideways counts this many times a step up or down: a sign far to the side looks like the neighbor's.
const SIDEWAYS := 3.0


## One rectangle for each size, centered on its spot and held inside `free`; a size of nothing (a free lot) gives an
## empty one. With two rows the odd lots stand in the lower one, and the pair moves up when it has no room below.
static func cards(sizes: Array[Vector2], spots: Array[Vector2], free: Rect2, rows: int) -> Array[Rect2]:
	var high := 0.0
	for one in sizes:
		high = maxf(high, one.y)
	var block := high * rows + GAP_PX * (rows - 1)
	var out: Array[Rect2] = []
	for i in sizes.size():
		if sizes[i] == Vector2.ZERO:
			out.append(Rect2())
			continue
		var top := minf(spots[i].y - high * 0.5, free.end.y - block - GAP_PX)
		top = maxf(top, free.position.y + GAP_PX) + (i % rows) * (high + GAP_PX)
		out.append(inside(Rect2(Vector2(spots[i].x - sizes[i].x * 0.5, top), sizes[i]), free))
	return out


## Cards that hang under their own spot, for the end of the party. `split` is how many of the first are the champions'
## (x) and the number of rows (y): theirs hang right under their spot, every other one a card lower with two rows. The
## others move off `taken` and off each other.
static func hung(sizes: Array[Vector2], spots: Array[Vector2], split: Vector2i, free: Rect2,
		taken: Array[Rect2]) -> Array[Rect2]:
	var standing := split.x
	var rows := split.y
	var out: Array[Rect2] = []
	var used := taken.duplicate()
	for i in sizes.size():
		var lower := (i % rows) * (sizes[i].y + GAP_PX) if i < standing else 0.0
		var box := inside(Rect2(spots[i] + Vector2(-sizes[i].x * 0.5, lower), sizes[i]), free)
		if i >= standing:
			var level := beside(box, used, free, box.size.x)
			box = level if level.has_area() else clear_of(box, used, free)
		out.append(box)
		used.append(box)
	return out


## `box` at its own height, moved sideways by `most` at the most until it covers none of the `taken` ones; empty when
## there is no such place.
static func beside(box: Rect2, taken: Array[Rect2], free: Rect2, most: float) -> Rect2:
	var from := inside(box, free)
	if not _hits(from, taken):
		return from
	var best := Rect2()
	var near := most
	for other in taken:
		for x: float in [other.position.x - from.size.x - GAP_PX, other.end.x + GAP_PX]:
			var tried := inside(Rect2(Vector2(x, from.position.y), from.size), free)
			var away := absf(tried.position.x - from.position.x)
			if away <= near and not _hits(tried, taken):
				best = tried
				near = away
	return best


## Whether every card after the first `standing` covers nothing of `taken`.
static func apart(rects: Array[Rect2], taken: Array[Rect2], standing: int) -> bool:
	for i in range(standing, rects.size()):
		if _hits(rects[i], taken):
			return false
	return true


## Whether every card's top middle is within `most` px of its own spot.
static func within(rects: Array[Rect2], spots: Array[Vector2], most: float) -> bool:
	for i in rects.size():
		if (rects[i].position + Vector2(rects[i].size.x * 0.5, 0)).distance_to(spots[i]) > most:
			return false
	return true


## Whether no card covers another and all are inside `free`.
static func fits(rects: Array[Rect2], free: Rect2) -> bool:
	for i in rects.size():
		if not rects[i].has_area():
			continue
		if not free.encloses(rects[i]):
			return false
		for j in range(i + 1, rects.size()):
			if rects[i].grow(GAP_PX * 0.5).intersects(rects[j]):
				return false
	return true


## `box` moved inside `free`, sizes kept.
static func inside(box: Rect2, free: Rect2) -> Rect2:
	var room := free.grow(-GAP_PX)
	box.position = box.position.clamp(room.position, (room.end - box.size).max(room.position))
	return box


## `box` inside `free`, covering none of the `taken` ones: left where it is if it can be, else moved to the nearest
## place above, below or beside one of them. Left at its spot when there is no such place.
static func clear_of(box: Rect2, taken: Array[Rect2], free: Rect2) -> Rect2:
	var from := inside(box, free)
	if not _hits(from, taken):
		return from
	var best := from
	var near := INF
	for other in taken:
		for at: Vector2 in [Vector2(from.position.x, other.position.y - from.size.y - GAP_PX),
				Vector2(from.position.x, other.end.y + GAP_PX),
				Vector2(other.position.x - from.size.x - GAP_PX, from.position.y),
				Vector2(other.end.x + GAP_PX, from.position.y)]:
			var tried := inside(Rect2(at, from.size), free)
			var moved := tried.position - from.position
			var away := Vector2(moved.x * SIDEWAYS, moved.y).length_squared()
			if away < near and not _hits(tried, taken):
				best = tried
				near = away
	return best


static func _hits(box: Rect2, taken: Array[Rect2]) -> bool:
	for other in taken:
		if other.has_area() and box.intersects(other):
			return true
	return false
