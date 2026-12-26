## The name cut into wooden puzzle pieces: each letter of the title font in two, with a jigsaw knob between them. All of
## it is worked out once, at one letter size, and scaled by whoever draws it.
extends RefCounted

const Style := preload("res://scripts/style.gd")
const Piece := preload("res://scripts/title/title_piece.gd")

const WORDS := "Thumb Party"
## The letter size the shapes are worked out at.
const PX := 200.0
## A letter takes this much of its width, so that the outlines do not touch.
const ROOM := 1.04
## Each letter's color number and lean, in reading order; all eight colors appear.
const LETTERS: Array[int] = [0, 1, 6, 7, 2, 4, 5, 3]
const TILTS: Array[float] = [-0.05, 0.035, -0.02, 0.045, -0.035, 0.03, -0.045, 0.02]
## A letter's cut: upright (1) or level (0), at which share of its width or height, and which way the knob points.
const CUTS: Array[Vector3] = [Vector3(1, 0.70, 1), Vector3(0, 0.56, 1), Vector3(0, 0.52, -1), Vector3(0, 0.50, 1),
	Vector3(1, 0.5, 1), Vector3(1, 0.5, -1), Vector3(1, 0.5, 1), Vector3(1, 0.52, -1), Vector3(1, 0.44, 1),
	Vector3(0, 0.50, 1)]
## The dark edge's width, the wood's depth, and the drop of the painted shade, as shares of the letter size.
const EDGE := 0.085
const DEPTH := 0.07
const SHADE_DROP := Vector2(0.03, 0.11)

static var _cut_once: Array[Piece] = []


## Every piece with its home, the first word's middle line at y = 0 and the name starting at x = 0.
static func all() -> Array[Piece]:
	if _cut_once.is_empty():
		_cut_once = _make()
	return _cut_once


## What the finished name covers, edge, depth and shade included.
static func bounds() -> Rect2:
	var out := Rect2()
	var first := true
	for piece in all():
		var turn := Transform2D(piece.tilt, piece.home)
		for p in piece.shape:
			var box := Rect2(turn * p, Vector2.ZERO).grow(PX * EDGE * 0.5)
			box = box.expand(box.end + Vector2(SHADE_DROP.x, SHADE_DROP.y) * PX)
			out = box if first else out.merge(box)
			first = false
	return out


static func _make() -> Array[Piece]:
	var font := Style.title_font()
	var out: Array[Piece] = []
	var x := 0.0
	var letters := 0
	for letter in WORDS:
		var wide := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, int(PX)).x * ROOM
		if letter != " ":
			var parts := _cut(_outline(font, letter), CUTS[letters])
			for part: PackedVector2Array in parts:
				out.append(_piece(part, Vector2(x + wide * 0.5, 0.0), wide, letters))
			letters += 1
		x += wide
	return out


## One part of a letter as a piece: its shape about its own middle, and where that middle belongs.
static func _piece(part: PackedVector2Array, middle: Vector2, wide: float, letter: int) -> Piece:
	var piece := Piece.new()
	var own := _box(part).get_center()
	for p in part:
		piece.shape.append(p - own)
	var inner := Geometry2D.offset_polygon(piece.shape, -PX * 0.022, Geometry2D.JOIN_ROUND)
	if not inner.is_empty():
		piece.rim = inner[0]
		piece.rim.append(piece.rim[0])
	piece.color_number = LETTERS[letter % LETTERS.size()]
	piece.tilt = TILTS[letter % TILTS.size()]
	# The letter stands on its baseline, about its own middle, and leans as a whole.
	piece.home = middle + (Vector2(-wide * 0.5, PX * 0.3) + own).rotated(piece.tilt)
	return piece


## The letter's outline: its outer ring (the outer ones joined) first, then its holes.
static func _outline(font: Font, letter: String) -> Array[PackedVector2Array]:
	var server := TextServerManager.get_primary_interface()
	var line := TextLine.new()
	line.add_string(letter, font, int(PX))
	var glyph: Dictionary = server.shaped_text_get_glyphs(line.get_rid())[0]
	var font_rid: RID = glyph["font_rid"]
	var index: int = glyph["index"]
	var found: Dictionary = server.font_get_glyph_contours(font_rid, int(PX), index)
	var points: PackedVector3Array = found["points"]
	var ends: PackedInt32Array = found["contours"]
	var rings: Array[PackedVector2Array] = []
	var start := 0
	for end in ends:
		rings.append(_flat(points.slice(start, end + 1)))
		start = end + 1
	return _sorted(rings)


static func _sorted(rings: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var biggest := 0
	for i in rings.size():
		if absf(_area(rings[i])) > absf(_area(rings[biggest])):
			biggest = i
	var outer: Array[PackedVector2Array] = []
	var holes: Array[PackedVector2Array] = []
	for ring in rings:
		if signf(_area(ring)) == signf(_area(rings[biggest])):
			outer.append(ring)
		else:
			holes.append(ring)
	var joined: PackedVector2Array = outer[0]
	for i in range(1, outer.size()):
		joined = Geometry2D.merge_polygons(joined, outer[i])[0]
	var out: Array[PackedVector2Array] = [joined]
	out.append_array(holes)
	return out


## A contour's points (x, y, tag) with the point halfway between two curve controls written out.
static func _full(points: PackedVector3Array) -> Array[Vector3]:
	var full: Array[Vector3] = []
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		full.append(a)
		if int(a.z) == TextServer.CONTOUR_CURVE_TAG_OFF_CONIC and int(b.z) == TextServer.CONTOUR_CURVE_TAG_OFF_CONIC:
			full.append(Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, TextServer.CONTOUR_CURVE_TAG_ON))
	return full


## A contour as a polygon, its curves cut into short lines.
static func _flat(points: PackedVector3Array) -> PackedVector2Array:
	var full := _full(points)
	var count := full.size()
	var first := 0
	while int(full[first].z) != TextServer.CONTOUR_CURVE_TAG_ON:
		first += 1
	var out := PackedVector2Array()
	var i := 0
	while i < count:
		var run: Array[Vector2] = []
		for k in 4:
			var p := full[(first + i + k) % count]
			run.append(Vector2(p.x, p.y))
		var next := int(full[(first + i + 1) % count].z)
		if next == TextServer.CONTOUR_CURVE_TAG_ON:
			out.append(run[0])
			i += 1
		elif next == TextServer.CONTOUR_CURVE_TAG_OFF_CONIC:
			for k in 6:
				out.append(run[0].lerp(run[1], k / 6.0).lerp(run[1].lerp(run[2], k / 6.0), k / 6.0))
			i += 2
		else:
			for k in 8:
				out.append(run[0].bezier_interpolate(run[1], run[2], run[3], k / 8.0))
			i += 3
	return _without_doubles(out)


static func _without_doubles(ring: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in ring:
		if out.is_empty() or out[-1].distance_squared_to(p) > 0.25:
			out.append(p)
	if out.size() > 1 and out[0].distance_squared_to(out[-1]) <= 0.25:
		out.remove_at(out.size() - 1)
	return out


## The letter in two or more parts along a jigsaw line.
static func _cut(outline: Array[PackedVector2Array], how: Vector3) -> Array[PackedVector2Array]:
	var outer := outline[0]
	var holes := outline.slice(1)
	var line := _jigsaw(outline, how)
	var found: Array[PackedVector2Array] = []
	found.append_array(Geometry2D.intersect_polygons(outer, line))
	found.append_array(Geometry2D.clip_polygons(outer, line))
	for hole: PackedVector2Array in holes:
		var next: Array[PackedVector2Array] = []
		for part in found:
			next.append_array(Geometry2D.clip_polygons(part, hole))
		found = next
	var out: Array[PackedVector2Array] = []
	for part in found:
		if absf(_area(part)) > PX * PX * 0.004:
			out.append(part)
	return out


## Where the cut runs: through the first hole of a level cut, else at the share the cut names.
static func _level(outline: Array[PackedVector2Array], how: Vector3) -> float:
	var upright := how.x > 0.5
	if outline.size() > 1 and not upright:
		return _box(outline[1]).get_center().y
	var box := _box(outline[0])
	return box.position.x + box.size.x * how.y if upright else box.position.y + box.size.y * how.y


## The widest stretch of wood on the cut, where the knob sits.
static func _widest(outline: Array[PackedVector2Array], level: float, upright: bool) -> Vector2:
	var box := _box(outline[0])
	var best := Vector2.ZERO
	var from := INF
	var u := box.position.y if upright else box.position.x
	var end := box.end.y if upright else box.end.x
	while u <= end + 1.0:
		var p := Vector2(level, u) if upright else Vector2(u, level)
		var solid := Geometry2D.is_point_in_polygon(p, outline[0])
		for hole: PackedVector2Array in outline.slice(1):
			solid = solid and not Geometry2D.is_point_in_polygon(p, hole)
		if solid and from == INF:
			from = u
		elif not solid and from != INF:
			if u - from > best.y - best.x:
				best = Vector2(from, u)
			from = INF
		u += 1.0
	return best


## The polygon on one side of the cut.
static func _jigsaw(outline: Array[PackedVector2Array], how: Vector3) -> PackedVector2Array:
	var upright := how.x > 0.5
	var level := _level(outline, how)
	var best := _widest(outline, level, upright)
	var box := _box(outline[0])
	var low := (box.position.y if upright else box.position.x) - PX
	var high := (box.end.y if upright else box.end.x) + PX
	var knob := (best.x + best.y) * 0.5
	var r := minf((best.y - best.x) * 0.27, PX * 0.06)
	var way := how.z
	var line := PackedVector2Array([Vector2(low, level), Vector2(knob - r * 0.62, level)])
	var centre := Vector2(knob, level + way * r * 1.05)
	for k in 13:
		var a := lerpf(-0.72, PI + 0.72, k / 12.0)
		line.append(centre + Vector2(-cos(a) * r, way * sin(a) * r))
	line.append_array([Vector2(knob + r * 0.62, level), Vector2(high, level), Vector2(high, level - PX * 2.0),
		Vector2(low, level - PX * 2.0)])
	if upright:
		for i in line.size():
			line[i] = Vector2(line[i].y, line[i].x)
	return line


static func _box(ring: PackedVector2Array) -> Rect2:
	var out := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		out = out.expand(p)
	return out


static func _area(ring: PackedVector2Array) -> float:
	var sum := 0.0
	for i in ring.size():
		sum += ring[i].cross(ring[(i + 1) % ring.size()])
	return sum * 0.5
