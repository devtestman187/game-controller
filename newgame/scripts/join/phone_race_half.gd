## One half of the phone's race page: a finger anywhere on it steers its way. Draws the arrow that says which way,
## lighter while held. It takes no input itself; the race page reads the fingers.
extends Control

const Style := preload("res://scripts/style.gd")

## The arrow's disc, as shares of the area's height: its radius, and how far down its middle is.
const DISC_RADIUS_SHARE := 0.2
const DISC_TOP_SHARE := 0.56
## A screen whose width is under this many heights is an iPad's shape (1.52 at most; a tablet's 16:10 is 1.6). Hands
## hold it at its lower half, so the disc stands lower, and its outer edge this share of the width from the side.
const TALL_SCREEN := 1.55
const TALL_TOP_SHARE := 0.68
const TALL_SIDE_GAP := 0.05
## The arrow's tip and base from the disc's middle, and half its base, as shares of the radius.
const TIP := 0.6
const BASE := 0.35
const HALF_BASE := 0.55
## The line between the halves, as a share of the area's height, so that a child sees there are two.
const EDGE_SHARE := 0.012
const HELD_TINT := Color(1, 1, 1, 0.3)

## -1 the left half, 1 the right one.
var side := 0
var held := false

## The disc's middle and radius in this half's own px.
var _middle := Vector2.ZERO
var _radius := 0.0
var _edge := 0.0


func _init(way: int) -> void:
	side = way
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `screen` is this half's rect on the screen; `area` the safe area, which the arrow keeps to.
func lay_out(screen: Rect2, area: Rect2) -> void:
	position = screen.position
	size = screen.size
	_radius = area.size.y * DISC_RADIUS_SHARE
	_edge = area.size.y * EDGE_SHARE
	var across := area.position.x + area.size.x * (0.5 + 0.25 * side)
	var down := DISC_TOP_SHARE
	if screen.size.x * 2.0 < screen.size.y * TALL_SCREEN:
		var inset := area.size.x * TALL_SIDE_GAP + _radius
		across = area.position.x + inset if side < 0 else area.end.x - inset
		down = TALL_TOP_SHARE
	_middle = Vector2(across, area.position.y + area.size.y * down) - position
	queue_redraw()


func show_held(now: bool) -> void:
	if now != held:
		held = now
		queue_redraw()


## Where the arrow's disc is on the screen.
func arrow_rect() -> Rect2:
	return Rect2(global_position + _middle - Vector2.ONE * _radius, Vector2.ONE * _radius * 2.0)


func _draw() -> void:
	if held:
		draw_rect(Rect2(Vector2.ZERO, size), HELD_TINT)
	# Each half draws its share of the line, on its inner side.
	var line_left := size.x - _edge / 2.0 if side < 0 else 0.0
	draw_rect(Rect2(line_left, 0, _edge / 2.0, size.y), Style.CARD)
	draw_circle(_middle, _radius, Style.CARD, true, -1.0, true)
	var points := PackedVector2Array([
		_middle + Vector2(side * TIP, 0) * _radius,
		_middle + Vector2(-side * BASE, -HALF_BASE) * _radius,
		_middle + Vector2(-side * BASE, HALF_BASE) * _radius,
	])
	draw_colored_polygon(points, Style.INK)
