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

var _placed := false
var _holding := false
var _hop := 1.0
var _hop_from := Vector2.ZERO
var _rest_s := 0.0


## held is the held piece's outline on the board, empty when the hand is.
func step(pointer: Vector2, held: PackedVector2Array, delta_s: float) -> void:
	if sent_to.is_finite():
		_follow(sent_to, delta_s)
		gloves = _resting_gloves()
		return
	var box := _box(held)
	var middle := pointer if held.is_empty() else box.get_center()
	var foot_y := _foot_y(middle.y)
	var picked_up := not held.is_empty() and not _holding
	_holding = not held.is_empty()
	_rest_s = maxf(0.0, _rest_s - delta_s)
	if picked_up or not _placed:
		var chosen := _best_side(held, middle, foot_y)
		if _placed and chosen != side:
			_start_hop()
		side = chosen
	elif not _fits(held, middle, foot_y, side) and _fits(held, middle, foot_y, -side):
		side = -side
		_start_hop()
	elif not _holding and _rest_s == 0.0 and _makes_room(middle, foot_y):
		side = -side
		_rest_s = REST_S
		_start_hop()
	gloves = _gloves(held, middle, foot_y)
	_follow(Vector2(_foot_x(held, middle, foot_y, side), foot_y), delta_s)


## Takes the gloves off the piece without a step: the feet stay where they are.
func let_go() -> void:
	if _holding:
		_holding = false
		gloves = _resting_gloves()


func hopping() -> bool:
	return _hop < 1.0


## How high over its place it is in a hop.
func hop_height() -> float:
	return sin(clampf(_hop, 0.0, 1.0) * PI) * HOP_HIGH


func too_small() -> bool:
	return room.size.x < 2.0 * HALF_WIDE or room.size.y + TALL / 2.0 < TALL + BELOW


func _start_hop() -> void:
	_hop = 0.0
	_hop_from = feet


func _follow(to: Vector2, delta_s: float) -> void:
	if not _placed:
		_placed = true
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
		var spot := Vector2(_foot_x(held, middle, foot_y, way), foot_y)
		var near := _nearest(spot)
		var space := room.end.x - middle.x if way > 0.0 else middle.x - room.position.x
		var value := near + 10.0 * space / maxf(room.size.x, 1.0)
		if _fits(held, middle, foot_y, way):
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
	var none := PackedVector2Array()
	return _nearest(Vector2(_foot_x(none, middle, foot_y, side), foot_y)) < CROWD \
		and _fits(none, middle, foot_y, -side) \
		and _nearest(Vector2(_foot_x(none, middle, foot_y, -side), foot_y)) >= CROWD


## How far the nearest other toy is, OTHERS_FAR at most.
func _nearest(spot: Vector2) -> float:
	var near := OTHERS_FAR
	for other in others:
		near = minf(near, spot.distance_to(other))
	return near


func _fits(held: PackedVector2Array, middle: Vector2, foot_y: float, way: float) -> bool:
	var x := _foot_x(held, middle, foot_y, way)
	return x - HALF_WIDE >= room.position.x and x + HALF_WIDE <= room.end.x


## The gloves' two rows on the screen, the upper one first.
func _rows(held: PackedVector2Array, foot_y: float) -> Vector2:
	var box := _box(held)
	var apart := minf(GLOVES_APART, box.size.y * SMALL_SHARE)
	var mid := clampf(foot_y - UNDER, box.position.y + 2.0 * apart, box.end.y - 2.0 * apart)
	return Vector2(mid - apart, mid + apart)


func _foot_x(held: PackedVector2Array, middle: Vector2, foot_y: float, way: float) -> float:
	if held.is_empty():
		return middle.x + way * STAND_EMPTY
	var rows := _rows(held, foot_y)
	var edge := maxf(way * _edge_x(held, rows.x, way), way * _edge_x(held, rows.y, way))
	# Never over the piece's middle, however narrow the piece is where the gloves are.
	return way * maxf(edge + STAND, way * middle.x + HALF_WIDE + 0.2)


func _gloves(held: PackedVector2Array, middle: Vector2, foot_y: float) -> PackedVector2Array:
	if held.is_empty():
		var x := middle.x + side * REACH_SHORT
		return PackedVector2Array([Vector2(x, middle.y - 1.2), Vector2(x, middle.y + 1.2)])
	var rows := _rows(held, foot_y)
	return PackedVector2Array([Vector2(_edge_x(held, rows.x, side), rows.x),
		Vector2(_edge_x(held, rows.y, side), rows.y)])


## Where the gloves are of a toy that reaches for no pointer and no piece.
func _resting_gloves() -> PackedVector2Array:
	return _gloves(PackedVector2Array(), feet - Vector2(side * STAND_EMPTY, UNDER), feet.y)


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
