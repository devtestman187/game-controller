## A soft arrow in each lower corner, one per half of the screen, lit while that side is held. It only draws.
extends Control

const Steer := preload("res://scripts/rally/steer.gd")
const Style := preload("res://scripts/style.gd")

## The disc's radius and its distance from the edges, as shares of the safe height.
const RADIUS := 0.11
const MARGIN := 0.03
## See-through at rest, so that the road shows under it; nearly solid while held.
const REST := Color(1, 1, 1, 0.45)
const HELD := Color(Style.ACCENT, 0.9)

var lit := Steer.Kind.NONE
var _safe := Rect2()
var _across_px := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## across_px: a disc's width; the HUD gives less than 2 * RADIUS of the height where the car needs the room.
func lay_out(safe: Rect2, across_px: float) -> void:
	_safe = safe
	_across_px = across_px
	queue_redraw()


func show_held(held: Steer.Kind) -> void:
	if held != lit:
		lit = held
		queue_redraw()


func arrow_rect(side: Steer.Kind) -> Rect2:
	var across := _across_px
	var margin := _safe.size.y * MARGIN
	var left := _safe.position.x + margin
	if side == Steer.Kind.RIGHT:
		left = _safe.end.x - margin - across
	return Rect2(left, _safe.end.y - margin - across, across, across)


func _draw() -> void:
	for side: Steer.Kind in [Steer.Kind.LEFT, Steer.Kind.RIGHT]:
		var box := arrow_rect(side)
		var middle := box.get_center()
		var r := box.size.x / 2.0
		var point := -1.0 if side == Steer.Kind.LEFT else 1.0
		draw_circle(middle, r, HELD if side == lit else REST)
		var head := PackedVector2Array([middle + Vector2(point * r * 0.55, 0),
			middle + Vector2(-point * r * 0.35, -r * 0.5), middle + Vector2(-point * r * 0.35, r * 0.5)])
		draw_colored_polygon(head, Style.CARD if side == lit else Color(Style.INK, 0.55))
