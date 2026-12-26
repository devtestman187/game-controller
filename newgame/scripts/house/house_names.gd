## The names under the houses: the star and count stay large on each foundation, each name stands on the pavement and
## road under its own house, in one row, or in two where neighbors would touch. One size for every name.
extends RefCounted

const Style := preload("res://scripts/style.gd")
const Writing := preload("res://scripts/house/house_writing.gd")

## The count's size as a share of the foundation's height: the number's line is this much higher than its size.
const COUNT_SHARE := 1.0 / 1.4
## The count shrinks under the names' least only to stay clear of its neighbor, and never under this, the least text a
## phone shows; a name shrinks under it only for names too wide for the whole picture.
const SMALLEST_PX := 14
const NAME_SMALLEST_PX := 12
## More room, as a share of the text's size, that two names in one row need to be read as two.
const AIR_SHARE := 0.5

## Room between two neighbors, in px.
var gap := 0.0
## The left (x) and right (y) edge the names stay between.
var span := Vector2.ZERO
## The least (x) and most (y) text size.
var sizes := Vector2i.ZERO
## The lowest a name may reach.
var low := 0.0


## The height of a name's row.
static func line(px: int) -> float:
	return ceilf(Style.title_font().get_height(px))


## Lefts of boxes of `widths` px, left to right, each at its center but clear of its neighbor and inside `span`.
static func spread(centers: Array[float], widths: Array[float], edges: Vector2, apart: float) -> Array[float]:
	var out: Array[float] = []
	var from := edges.x
	for i in centers.size():
		out.append(roundf(maxf(centers[i] - widths[i] * 0.5, from)))
		from = out[i] + widths[i] + apart
	var to := edges.y
	for i in range(centers.size() - 1, -1, -1):
		out[i] = floorf(minf(out[i], to - widths[i]))
		to = out[i] - apart
	return out


## `feet` and `tops` are each writing's foundation foot and top as seen.
func place(writings: Array[Writing], feet: Array[Vector2], tops: Array[Vector2]) -> void:
	var mark_px := _mark_px(writings, feet, tops)
	var marks: Array[float] = []
	var under := 0.0
	for i in writings.size():
		var high := writings[i].mark_size(mark_px).y
		# Centered on the foundation; one too high for it hangs down over its foot, never up over the floor's stars.
		var top := maxf(tops[i].y, (tops[i].y + feet[i].y - high) * 0.5)
		marks.append(roundf(top))
		under = maxf(under, maxf(feet[i].y, roundf(top) + high))
	under = ceilf(under)
	var px := _name_px(writings, feet, under)
	var rows := _rows(writings, feet, px)
	var lefts := _lefts(writings, feet, rows, px)
	for i in writings.size():
		var at := Vector2(lefts[i], under + rows[i] * line(px))
		writings[i].split(px, mark_px, at, Vector2(feet[i].x, marks[i]))


# As large as the foundation is high, but no wider than the room a house has.
func _mark_px(writings: Array[Writing], feet: Array[Vector2], tops: Array[Vector2]) -> int:
	var high := feet[0].y - tops[0].y
	var px := clampi(floori(high * COUNT_SHARE), sizes.x, sizes.y)
	var slot := _slot(feet)
	while px > SMALLEST_PX and writings.any(func(one: Writing) -> bool: return one.mark_size(px).x > slot - gap):
		px -= 1
	return px


func _slot(feet: Array[Vector2]) -> float:
	var out := span.y - span.x
	for i in range(1, feet.size()):
		out = minf(out, feet[i].x - feet[i - 1].x)
	return out


# The largest size at which every name stands under its own house, nearer to it than to a neighbor; names too wide for
# that shrink no further than the least, and then only until they stand side by side in the picture.
func _name_px(writings: Array[Writing], feet: Array[Vector2], under: float) -> int:
	for px in range(sizes.y, sizes.x - 1, -1):
		if _fits(writings, feet, px, under, _slot(feet) * 0.5):
			return px
	for px in range(sizes.x, NAME_SMALLEST_PX, -1):
		if _fits(writings, feet, px, under, INF):
			return px
	return NAME_SMALLEST_PX


# Whether the names stand above `low`, each within `off` px of its house's middle and still over it.
func _fits(writings: Array[Writing], feet: Array[Vector2], px: int, under: float, off: float) -> bool:
	var rows := _rows(writings, feet, px)
	if under + (rows.max() + 1) * line(px) > low + 1.0:
		return false
	var lefts := _lefts(writings, feet, rows, px)
	for i in writings.size():
		var wide := writings[i].name_size(px).x
		var away := absf(lefts[i] + wide * 0.5 - feet[i].x)
		if away > minf(off, wide * 0.5 - gap) or lefts[i] < span.x - 1.0:
			return false
	return true


# All in the first row, or every second one in the next where neighbors would touch.
func _rows(writings: Array[Writing], feet: Array[Vector2], px: int) -> Array[int]:
	var out: Array[int] = []
	out.resize(writings.size())
	out.fill(0)
	var touch := false
	for i in range(1, writings.size()):
		var half := (writings[i - 1].name_size(px).x + writings[i].name_size(px).x) * 0.5
		# A letter's half of air, too: two names side by side must not read as one.
		touch = touch or half + gap + px * AIR_SHARE > feet[i].x - feet[i - 1].x
	if touch:
		for i in writings.size():
			out[i] = i % 2
	return out


func _lefts(writings: Array[Writing], feet: Array[Vector2], rows: Array[int], px: int) -> Array[float]:
	var out: Array[float] = []
	out.resize(writings.size())
	for row in 2:
		var at: Array[int] = []
		var centers: Array[float] = []
		var widths: Array[float] = []
		for i in writings.size():
			if rows[i] == row:
				at.append(i)
				centers.append(feet[i].x)
				widths.append(writings[i].name_size(px).x)
		var lefts := spread(centers, widths, span, gap)
		for n in at.size():
			out[at[n]] = lefts[n]
	return out
