## The card's pictures, drawn so that they need no words and no files: the Rally's toy cars, how to steer (a thumb
## beside a left arrow and a thumb beside a right arrow), and the Shape Race's pieces.
extends Control

enum Art { CARS, CONTROLS, PIECES }

## A square cut in four pieces, as shares of its side; the last one lies beside it, still to be put in.
## Plain arrays: a constant of packed arrays gave the script 24 values for each three points.
const PIECES_CUT: Array[Array] = [
	[Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.5, 0.5)],
	[Vector2(0.0, 0.0), Vector2(0.5, 0.5), Vector2(0.0, 1.0)],
	[Vector2(0.0, 1.0), Vector2(0.5, 0.5), Vector2(1.0, 1.0)],
	[Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.5, 0.5)]]

const Style := preload("res://scripts/style.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")

const SKIN := Color("#f3c9a0")
## The ink line round a part, as a share of the picture's height.
const LINE := 0.04
## Widths as shares of the height: one car, one arrow button, one thumb, and the gap between things.
const CAR_WIDE := 1.6
const KEY_WIDE := 1.1
const THUMB_WIDE := 0.34
const GAP := 0.25
## A car's parts as shares of its width and height: body, cabin, window and wheels.
const BODY := Rect2(0.0, 0.38, 1.0, 0.4)
const CABIN := Rect2(0.2, 0.06, 0.52, 0.42)
const WINDOW := Rect2(0.3, 0.14, 0.32, 0.22)
const WHEELS: Array[float] = [0.22, 0.78]
const WHEEL_AT := 0.79
const WHEEL_RADIUS := 0.2
## An arrow head in its button: the tip and the two other corners of the left one.
const ARROW: Array[Vector2] = [Vector2(0.28, 0.5), Vector2(0.66, 0.22), Vector2(0.66, 0.78)]
## A thumb's two ends, as shares of the height.
const THUMB_TIP := 0.28
const THUMB_ROOT := 0.82
## The nail's width and height, and how far it starts above the tip's middle, as shares of the thumb's width.
const NAIL := Vector2(0.55, 0.75)
const NAIL_UP := 0.25

var _art: Art


func _init(shows: Art) -> void:
	_art = shows
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func art() -> Art:
	return _art


func _draw() -> void:
	var high := size.y
	var line := high * LINE
	if _art == Art.PIECES:
		_pieces(line)
		return
	if _art == Art.CARS:
		var wide := high * CAR_WIDE
		var left := (size.x - wide * 2.0 - high * GAP) / 2.0
		for i in 2:
			_car(Rect2(left + (wide + high * GAP) * i, 0.0, wide, high - line), PlayerColors.COLORS[i], line)
		return
	var key := high * KEY_WIDE
	var thumb := high * THUMB_WIDE
	var gap := high * GAP
	var at := (size.x - (key + thumb) * 2.0 - gap * 3.0) / 2.0
	_key(Rect2(at, 0.0, key, high), false, line)
	at += key + gap
	_thumb(at + thumb / 2.0, thumb, line)
	at += thumb + gap
	_thumb(at + thumb / 2.0, thumb, line)
	at += thumb + gap
	_key(Rect2(at, 0.0, key, high), true, line)


## The puzzle picture's pieces as drawn at this size; none before the card is laid out.
func piece_shapes() -> Array[PackedVector2Array]:
	var line := size.y * LINE
	var side := size.y - line
	var shapes: Array[PackedVector2Array] = []
	# Not placed yet: an outline of no length has no direction.
	if side <= 0.0:
		return shapes
	var left := (size.x - side * 2.0 - size.y * GAP) / 2.0
	for i in PIECES_CUT.size():
		# The last piece stands a gap and a half side to the right, over its empty place.
		var beside := Vector2(side + size.y * GAP - side / 2.0, 0.0) if i == PIECES_CUT.size() - 1 else Vector2.ZERO
		var corners := PackedVector2Array()
		for share: Vector2 in PIECES_CUT[i]:
			corners.append(Vector2(left, line / 2.0) + beside + share * side)
		shapes.append(corners)
	return shapes


func _pieces(line: float) -> void:
	var shapes := piece_shapes()
	for i in shapes.size():
		var corners := shapes[i]
		draw_colored_polygon(corners, PlayerColors.COLORS[i])
		# Edge by edge with a dot on each corner, for round joints.
		for at in corners.size():
			draw_line(corners[at], corners[(at + 1) % corners.size()], Style.INK, line, true)
			draw_circle(corners[at], line / 2.0, Style.INK, true, -1.0, true)


func _car(box: Rect2, color: Color, line: float) -> void:
	_block(_within(box, CABIN), Kit.WHITE, line)
	_block(_within(box, WINDOW), color.lightened(0.6), line / 2.0)
	_block(_within(box, BODY), color, line)
	for share in WHEELS:
		var at := box.position + Vector2(share, WHEEL_AT) * box.size
		draw_circle(at, box.size.y * WHEEL_RADIUS, Style.INK, true, -1.0, true)
		draw_circle(at, box.size.y * WHEEL_RADIUS / 2.5, Kit.WHITE, true, -1.0, true)


func _key(box: Rect2, to_right: bool, line: float) -> void:
	_block(box.grow(-line / 2.0), Style.CARD, line)
	var head := PackedVector2Array()
	for share in ARROW:
		var across := 1.0 - share.x if to_right else share.x
		head.append(box.position + Vector2(across, share.y) * box.size)
	draw_colored_polygon(head, Style.INK)


func _thumb(middle: float, wide: float, line: float) -> void:
	var tip := Vector2(middle, size.y * THUMB_TIP)
	var root := Vector2(middle, size.y * THUMB_ROOT)
	for part: Array in [[Style.INK, wide], [SKIN, wide - line * 2.0]]:
		var color: Color = part[0]
		var across: float = part[1]
		draw_line(tip, root, color, across)
		draw_circle(tip, across / 2.0, color, true, -1.0, true)
		draw_circle(root, across / 2.0, color, true, -1.0, true)
	# The nail tells a thumb from a plain peg.
	var nail := Vector2(wide * NAIL.x, wide * NAIL.y)
	_block(Rect2(tip - Vector2(nail.x / 2.0, wide * NAIL_UP), nail), SKIN.lightened(0.6), line / 2.0)


func _block(box: Rect2, color: Color, line: float) -> void:
	draw_style_box(Parts.box(color, Style.INK, maxi(roundi(line), 1), size.y * 4.0), box)


static func _within(box: Rect2, shares: Rect2) -> Rect2:
	return Rect2(box.position + shares.position * box.size, shares.size * box.size)
