## Where the carrying toy stands and where its gloves are, in field units (y down the screen). It stands beside the
## piece it holds, at the piece's edge; the piece never moves for it. It knows no nodes and no clock.
extends RefCounted

## A toy's size on the screen: half its width, its height over its feet and what its ring takes below them.
const HALF_WIDE := 4.4
const TALL := 11.5
const BELOW := 2.8
## From the piece's edge (or the pointer) to the feet: far enough that the arms show and the gloves stay off the face.
const STAND := 4.9
## The feet are this far below the piece's middle, so that the gloves are at the belly and under the chin.
const UNDER := 3.0
## The gloves are this far above and below the middle between them; closer on a small piece.
const GLOVES_APART := 1.3
const SMALL_SHARE := 0.3
## The feet follow with this time constant: a steady move is followed this long behind, half of what is allowed.
const FOLLOW_S := 0.05
## A change of side is a hop this long and this high.
const HOP_S := 0.2
const HOP_HIGH := 4.0
## A toy this far off or farther does not matter for the choice of a side.
const OTHERS_FAR := 20.0
## A side with room beats any other reason, then one no other toy stands on, then the outer side of the board. The
## rest (the other toys' distance and the room's) is under 50 together.
const FITS_SCORE := 1000.0
const FREE_SCORE := 100.0
const OUTER_SCORE := 50.0
## Nearer than this to another toy, the two would stand in each other.
const CROWD := 2.0 * HALF_WIDE
## Having made room for another toy, it stays at least this long, so that two never dance around each other.
const REST_S := 0.8
## With its middle this near the board's, a piece has no outer side.
const MIDDLE_WIDTH := 0.5
## From the pointer to the feet with an empty hand: the toy leaves 2.6 to see what is under the pointer.
const STAND_EMPTY := HALF_WIDE + 2.6
## Its gloves then reach this far short of the pointer's middle.
const REACH_SHORT := 1.5

## Where it may stand: the board with its tray. Half a toy's height over the top is free too.
var room := Rect2(0, 0, 160, 90)
## The board whose picture is being built; the toy keeps to the outer side of its piece. Without one, the room.
var board := Rect2()
## Where the other toys stand.
var others := PackedVector2Array()
var feet := Vector2.ZERO
## Where it is sent to stand, whatever its hand does; none while not finite. It gets there in one hop.
var sent_to := Vector2.INF:
	set(value):
		if value != sent_to:
			sent_to = value
			_start_hop()
## No part of a standing toy goes over this line: the screen's edge, or the words above its board.
var ceiling := -INF
## The screen's left and right edge, where the room reaches them; no part of the toy goes past.
var walls := Vector2(-INF, INF)
## This toy's own height over its feet and half width, at least the plain ones: long ears, a wide head or a halo reach
## past them.
var tall := TALL
var half_wide := HALF_WIDE
var gloves := PackedVector2Array()
## 1 when it stands right of the piece or pointer, -1 left of it.
var side := 1.0

## Whether it has stood anywhere since it was made or started again.
var placed := false

var _holding := false
## The gloves' two rows on the held piece, the upper one first.
var _rows := Vector2.ZERO
var _hop := 1.0
var _hop_from := Vector2.ZERO
var _rest_s := 0.0


## A new round: it has stood nowhere yet. Where it may stand and its own size stay.
func restart() -> void:
	sent_to = Vector2.INF
	feet = Vector2.ZERO
	gloves.clear()
	side = 1.0
	placed = false
	_holding = false
	_hop = 1.0
	_rest_s = 0.0


## held is the held piece's outline on the board, empty when the hand is.
func step(pointer: Vector2, held: PackedVector2Array, delta_s: float) -> void:
	if sent_to.is_finite():
		_follow(sent_to, delta_s)
		_rest_gloves()
		return
	var box := _box(held)
	var middle := pointer if held.is_empty() else box.get_center()
	var foot_y := _foot_y(middle.y)
	var picked_up := not held.is_empty() and not _holding
	_holding = not held.is_empty()
	if _holding:
		_rows = _rows_on(box, foot_y)
	_rest_s = maxf(0.0, _rest_s - delta_s)
	var before := side
	var edges := _edges(held, side)
	var x := _foot_x(middle, edges, side)
	if picked_up or not placed:
		side = _best_side(held, middle, foot_y)
	elif not _fits(x) and _fits(_foot_x(middle, _edges(held, -side), -side)):
		side = -side
	elif not _holding and _rest_s == 0.0 and _makes_room(middle, foot_y):
		side = -side
		_rest_s = REST_S
	if side != before:
		edges = _edges(held, side)
		x = _foot_x(middle, edges, side)
		if placed:
			_start_hop()
	_put_gloves(middle, edges)
	_follow(Vector2(x, foot_y), delta_s)


## Takes the gloves off the piece without a step: the feet stay where they are.
func let_go() -> void:
	if _holding:
		_rest_gloves()


func hopping() -> bool:
	return _hop < 1.0


## How high over its place it is in a hop.
func hop_height() -> float:
	return sin(clampf(_hop, 0.0, 1.0) * PI) * HOP_HIGH


func _start_hop() -> void:
	_hop = 0.0
	_hop_from = feet


func _follow(to: Vector2, delta_s: float) -> void:
	if not placed:
		placed = true
		feet = to
	elif hopping():
		_hop = minf(1.0, _hop + delta_s / HOP_S)
		feet = _hop_from.lerp(to, smoothstep(0.0, 1.0, _hop))
	else:
		feet = feet.lerp(to, 1.0 - exp(-delta_s / FOLLOW_S))
	var left := maxf(room.position.x + HALF_WIDE, walls.x + half_wide)
	feet.x = clampf(feet.x, left, maxf(left, minf(room.end.x - HALF_WIDE, walls.y - half_wide)))
	var top := _least_y()
	feet.y = clampf(feet.y, top, maxf(top, room.end.y - BELOW))


func _foot_y(middle_y: float) -> float:
	var top := _least_y()
	return clampf(middle_y + UNDER, top, maxf(top, room.end.y - BELOW))


## The highest the feet go: half a plain toy over the room, but never so high that this one passes the ceiling.
func _least_y() -> float:
	return maxf(room.position.y + TALL / 2.0, ceiling + tall)


## What the toy covers on the screen, hops and all: its box in field units.
func covers() -> Rect2:
	var up := hop_height()
	return Rect2(feet.x - HALF_WIDE, feet.y - TALL - up, 2.0 * HALF_WIDE, TALL + BELOW + up)


## The side with room, then the free one, then the outer one of the board.
func _best_side(held: PackedVector2Array, middle: Vector2, foot_y: float) -> float:
	var best := 1.0
	var score := -INF
	var line := (board if board.has_area() else room).get_center().x
	var outer := 0.0 if absf(middle.x - line) < MIDDLE_WIDTH else signf(middle.x - line)
	for way: float in [1.0, -1.0]:
		var x := _foot_x(middle, _edges(held, way), way)
		var near := _nearest(Vector2(x, foot_y))
		var space := room.end.x - middle.x if way > 0.0 else middle.x - room.position.x
		var value := near + 10.0 * space / maxf(room.size.x, 1.0)
		if _fits(x):
			value += FITS_SCORE
		if near >= CROWD:
			value += FREE_SCORE
		if way == outer:
			value += OUTER_SCORE
		if value > score:
			score = value
			best = way
	return best


## With an empty hand: whether another toy stands where it stands and nobody on the other side.
func _makes_room(middle: Vector2, foot_y: float) -> bool:
	var here := _foot_x(middle, Vector2.ZERO, side)
	var there := _foot_x(middle, Vector2.ZERO, -side)
	return _nearest(Vector2(here, foot_y)) < CROWD and _fits(there) and _nearest(Vector2(there, foot_y)) >= CROWD


## How far the nearest other toy is, OTHERS_FAR at most.
func _nearest(spot: Vector2) -> float:
	var near := OTHERS_FAR
	for other in others:
		near = minf(near, spot.distance_to(other))
	return near


func _fits(x: float) -> bool:
	return x - HALF_WIDE >= room.position.x and x + HALF_WIDE <= room.end.x


func _rows_on(box: Rect2, foot_y: float) -> Vector2:
	var apart := minf(GLOVES_APART, box.size.y * SMALL_SHARE)
	var mid := clampf(foot_y - UNDER, box.position.y + 2.0 * apart, box.end.y - 2.0 * apart)
	return Vector2(mid - apart, mid + apart)


## How far the held piece reaches to this side at the gloves' two rows; nothing for an empty hand.
func _edges(held: PackedVector2Array, way: float) -> Vector2:
	return Vector2(_edge_x(held, _rows.x, way), _edge_x(held, _rows.y, way)) if _holding else Vector2.ZERO


## Where the feet go on this side of the pointer, or of the piece with these edges.
func _foot_x(middle: Vector2, edges: Vector2, way: float) -> float:
	if not _holding:
		return middle.x + way * STAND_EMPTY
	# Never over the piece's middle, however narrow the piece is where the gloves are.
	return way * maxf(maxf(way * edges.x, way * edges.y) + STAND, way * middle.x + HALF_WIDE + 0.2)


func _put_gloves(middle: Vector2, edges: Vector2) -> void:
	gloves.resize(2)
	if _holding:
		gloves[0] = Vector2(edges.x, _rows.x)
		gloves[1] = Vector2(edges.y, _rows.y)
	else:
		var x := middle.x + side * REACH_SHORT
		gloves[0] = Vector2(x, middle.y - 1.2)
		gloves[1] = Vector2(x, middle.y + 1.2)


## The gloves of a toy that reaches for no pointer and no piece.
func _rest_gloves() -> void:
	_holding = false
	_put_gloves(feet - Vector2(side * STAND_EMPTY, UNDER), Vector2.ZERO)


## The outline's farthest point to this side along the line at height y.
static func _edge_x(outline: PackedVector2Array, y: float, way: float) -> float:
	var best := -INF
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		if (a.y - y) * (b.y - y) > 0.0:
			continue
		if is_equal_approx(a.y, b.y):
			best = maxf(best, maxf(way * a.x, way * b.x))
		else:
			best = maxf(best, way * lerpf(a.x, b.x, clampf((y - a.y) / (b.y - a.y), 0.0, 1.0)))
	return way * best


static func _box(outline: PackedVector2Array) -> Rect2:
	if outline.is_empty():
		return Rect2()
	var out := Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		out = out.expand(point)
	return out
