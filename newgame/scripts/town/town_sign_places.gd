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
