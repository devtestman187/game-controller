## Fills a part into an image row by row: each row is looked at on SUB lines, and on each line the stretches inside
## the part are worked out, so that whole stretches are filled in one call and only the edges point by point.
extends RefCounted

const Shape := preload("res://scripts/toys/head_picture_shape.gd")

## Lines looked at within one row of the picture; they soften the edges that run level.
const SUB := 3
## A point covered this far counts as covered whole.
const WHOLE := 0.999


## Paints the part into `image`, whose first row is the picture's row `top`. The part is given in the picture's own
## points.
static func fill(image: Image, part: Shape, top: int) -> void:
	var box := part.bounds()
	var first := maxi(floori(box.position.y), top)
	var last := mini(ceili(box.end.y), top + image.get_height())
	if last <= first:
		return
	if part.is_oval():
		for y in range(first, last):
			_oval_row(image, part, Vector2i(y - top, y))
		return
	# Each line's crossings of the part's edge, from left to right: a stretch inside runs from each to the next.
	var lines: Array[PackedFloat32Array] = []
	lines.resize((last - first) * SUB)
	_polygon(lines, part.points, first)
	for row in last - first:
		_row(image, Vector2i(first + row - top, row * SUB), lines, part.color)


static func _height(first: int, line: int) -> float:
	return first + (line + 0.5) / SUB


# The lines from height `low` up to `high`, as their first and the one past their last.
static func _span(count: int, first: int, low: float, high: float) -> Vector2i:
	return Vector2i(maxi(ceili((low - first) * SUB - 0.5), 0), mini(ceili((high - first) * SUB - 0.5), count))


# An oval has one stretch on each line, the same to both sides of its middle, so it needs no lists; most heads are
# mostly ovals. `row` is the image's row and the picture's row.
static func _oval_row(image: Image, part: Shape, row: Vector2i) -> void:
	var middle := part.points[0]
	var size := part.radius
	var halves := Vector3.ZERO
	for k in SUB:
		var down := (_height(row.y, k) - middle.y) / size.y
		halves[k] = size.x * sqrt(maxf(1.0 - down * down, 0.0))
	var widest := maxf(halves.x, maxf(halves.y, halves.z))
	if widest <= 0.0:
		return
	var narrowest := minf(halves.x, minf(halves.y, halves.z))
	var from := maxi(floori(middle.x - widest), 0)
	var to := mini(ceili(middle.x + widest), image.get_width())
	var whole_from := ceili(maxf(middle.x - narrowest, float(from)))
	var whole_to := floori(minf(middle.x + narrowest, float(to)))
	var color := part.color
	if whole_to > whole_from:
		image.fill_rect(Rect2i(whole_from, row.x, whole_to - whole_from, 1), color)
	else:
		whole_from = to
		whole_to = to
	var x := from
	while x < to:
		if x == whole_from and whole_to > whole_from:
			x = whole_to
			continue
		var left := x - middle.x
		var right := left + 1.0
		var covered := (maxf(minf(halves.x, right) - maxf(-halves.x, left), 0.0)
			+ maxf(minf(halves.y, right) - maxf(-halves.y, left), 0.0)
			+ maxf(minf(halves.z, right) - maxf(-halves.z, left), 0.0)) / SUB
		if covered >= WHOLE:
			image.set_pixel(x, row.x, color)
		elif covered > 0.002:
			image.set_pixel(x, row.x, image.get_pixel(x, row.x).blend(Color(color, covered)))
		x += 1


static func _polygon(lines: Array[PackedFloat32Array], points: PackedVector2Array, first: int) -> void:
	var count := lines.size()
	var a := points[-1]
	for b in points:
		# A line through a corner counts for one of its two edges only: the upper end is in, the lower one out.
		var span := _span(count, first, minf(a.y, b.y), maxf(a.y, b.y))
		if span.y > span.x:
			var slope := (b.x - a.x) / (b.y - a.y)
			for line in range(span.x, span.y):
				lines[line].append(a.x + (_height(first, line) - a.y) * slope)
		a = b
	for line in count:
		if lines[line].size() > 1:
			lines[line].sort()


# `place` is the image's row and that row's first line.
static func _row(image: Image, place: Vector2i, lines: Array[PackedFloat32Array], color: Color) -> void:
	# The stretch that is inside on every line, when there is one stretch on each.
	var inner := Vector2(-INF, INF)
	var outer := Vector2(INF, -INF)
	var plain := true
	for k in range(place.y, place.y + SUB):
		var cross := lines[k]
		var count := cross.size()
		plain = plain and count == 2
		if count > 1:
			inner = Vector2(maxf(inner.x, cross[0]), minf(inner.y, cross[1]))
			outer = Vector2(minf(outer.x, cross[0]), maxf(outer.y, cross[count - 1]))
	if outer.x >= outer.y:
		return
	var from := maxi(floori(outer.x), 0)
	var to := mini(ceili(outer.y), image.get_width())
	var whole_from := ceili(maxf(inner.x, float(from)))
	var whole_to := floori(minf(inner.y, float(to)))
	if plain and color.a >= 1.0 and whole_to > whole_from:
		image.fill_rect(Rect2i(whole_from, place.x, whole_to - whole_from, 1), color)
		_edge(image, Vector3i(from, whole_from, place.x), lines, place.y, color)
		_edge(image, Vector3i(whole_to, to, place.x), lines, place.y, color)
	else:
		_edge(image, Vector3i(from, to, place.x), lines, place.y, color)


# The points `span.x` up to `span.y` of the image's row `span.z`, whose lines start at `at`, each by how much of it
# the stretches cover; runs of whole points are filled in one call.
static func _edge(image: Image, span: Vector3i, lines: Array[PackedFloat32Array], at: int, color: Color) -> void:
	var run := span.x
	for x in range(span.x, span.y):
		var covered := 0.0
		var left := float(x)
		var right := left + 1.0
		for k in range(at, at + SUB):
			var cross := lines[k]
			for i in range(0, cross.size() - 1, 2):
				var part := minf(cross[i + 1], right) - maxf(cross[i], left)
				if part > 0.0:
					covered += part
		covered /= SUB
		if covered >= WHOLE and color.a >= 1.0:
			continue
		if x > run:
			image.fill_rect(Rect2i(run, span.z, x - run, 1), color)
		run = x + 1
		if covered > 0.002:
			var paint := Color(color, color.a * covered)
			image.set_pixel(x, span.z, image.get_pixel(x, span.z).blend(paint))
	if span.y > run:
		image.fill_rect(Rect2i(run, span.z, span.y - run, 1), color)
