## The flat shapes of the signs, added to a Mesher. Points are field units; "height" is the world's up. Every sign has
## its own shape, so that none has to be told from another by color: a cross for wrong, a check for ready, a dashed
## line for the hint.
extends RefCounted

const Models := preload("res://scripts/models.gd")

const INK := Color("#241c3a")
const WHITE := Color("#ffffff")
const WRONG := Color("#d63031")
const READY := Color("#1e8a4c")
const HINT := Color("#f2c230")

## A badge is about 30 px across on an 844x390 phone.
const BADGE_RADIUS := 3.6
## The dark edge that keeps the white badge clear of the cream board.
const BADGE_RIM := 0.6
const BADGE_STROKE := 1.3
## One part of a badge lies this much over the one under it.
const PART_STEP := 0.05
const DISC_CORNERS := 20
## A corner's tip lies at most this many half widths from the corner.
const MOST_TIP := 3.0
## The band also reaches half its width past both ends of a dash, so the gap seen is that much smaller.
const DASH := 1.8
const GAP := 4.2


## A band along every side of a closed outline; look is (width, height). The sides meet in one edge at each corner, so
## that no end of one stands out of the next.
static func outline(m: Models.Mesher, corners: PackedVector2Array, look: Vector2, color: Color) -> void:
	for quad in quads(corners, look):
		m.quad(quad, color)


## The four corners of the band along each side, in order around it.
static func quads(corners: PackedVector2Array, look: Vector2) -> Array[PackedVector3Array]:
	var outs := PackedVector2Array()
	for i in corners.size():
		outs.append(_corner_out(corners[i - 1], corners[i], corners[(i + 1) % corners.size()]) * look.x / 2.0)
	var out: Array[PackedVector3Array] = []
	for i in corners.size():
		var next := (i + 1) % corners.size()
		var quad := PackedVector3Array()
		for p: Vector2 in [corners[i] + outs[i], corners[next] + outs[next], corners[next] - outs[next],
				corners[i] - outs[i]]:
			quad.append(Vector3(p.x, look.y, p.y))
		out.append(quad)
	return out


# From a corner to where the edges of two bands of half width 1 meet; a needle's tip is cut off at MOST_TIP.
static func _corner_out(before: Vector2, at: Vector2, after: Vector2) -> Vector2:
	var first := (at - before).normalized().orthogonal()
	var both := first + (after - at).normalized().orthogonal()
	if both.is_zero_approx():
		return first
	var out := both.normalized()
	return out * minf(1.0 / maxf(out.dot(first), 0.001), MOST_TIP)


## The band broken into dashes that are counted on around the corners, so that short sides are dashed too.
static func dashes(m: Models.Mesher, corners: PackedVector2Array, look: Vector2, color: Color) -> void:
	var walked := 0.0
	for i in corners.size():
		var from := corners[i]
		var to := corners[(i + 1) % corners.size()]
		var length := from.distance_to(to)
		# Whole dash numbers, not steps along the side: adding up floats can stall just short of the next dash.
		for k in range(floori(walked / (DASH + GAP)), ceili((walked + length) / (DASH + GAP))):
			var start := maxf(k * (DASH + GAP) - walked, 0.0)
			var end := minf(k * (DASH + GAP) + DASH - walked, length)
			if end - start > 0.001:
				stroke(m, from.lerp(to, start / length), from.lerp(to, end / length), look, color)
		walked += length


## A straight band from a to b; look is (width, height). It runs half a width past both ends.
static func stroke(m: Models.Mesher, a: Vector2, b: Vector2, look: Vector2, color: Color) -> void:
	var along := (b - a).normalized() * look.x / 2.0
	var across := along.orthogonal()
	var quad := PackedVector3Array()
	for p: Vector2 in [a - along + across, b + along + across, b + along - across, a - along - across]:
		quad.append(Vector3(p.x, look.y, p.y))
	m.quad(quad, color)


## The upper parts first, each at its own height: as it fades (shape_crosses.gd) none then shows through another.
static func cross_badge(m: Models.Mesher, at: Vector2, height: float) -> void:
	for side: float in [1.0, -1.0]:
		var arm := Vector2(1.7, 1.7 * side)
		stroke(m, at - arm, at + arm, Vector2(BADGE_STROKE, height + PART_STEP * (1.75 + 0.25 * side)), WRONG)
	_disc(m, at, height)


static func check_badge(m: Models.Mesher, at: Vector2, height: float) -> void:
	_disc(m, at, height)
	var look := Vector2(BADGE_STROKE, height + 2 * PART_STEP)
	var low := at + Vector2(-0.5, 1.4)
	stroke(m, at + Vector2(-2.1, -0.1), low, look, READY)
	stroke(m, low, at + Vector2(2.1, -1.4), look, READY)


static func _disc(m: Models.Mesher, at: Vector2, height: float) -> void:
	m.disc(Vector3(at.x, height + PART_STEP, at.y), Vector2.ONE * BADGE_RADIUS, WHITE, DISC_CORNERS)
	m.disc(Vector3(at.x, height, at.y), Vector2.ONE * (BADGE_RADIUS + BADGE_RIM), INK, DISC_CORNERS)
