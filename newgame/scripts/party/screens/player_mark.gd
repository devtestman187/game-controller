## The ready tick, drawn so that no font needs the sign.
extends Control

## What is drawn: nothing or the ready tick.
enum Mark { NONE, READY }

const TICK_COLOR := Color("#2f8f3a")
## Its corners as shares of the square it is drawn in, and its width as a share of that square's side.
const TICK: Array[Vector2] = [Vector2(0.14, 0.55), Vector2(0.4, 0.8), Vector2(0.86, 0.22)]
const TICK_WIDE := 0.18

## Set it with show_mark.
var mark := Mark.NONE


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_mark(what: Mark) -> void:
	mark = what
	queue_redraw()


func _draw() -> void:
	if mark != Mark.READY:
		return
	var line := PackedVector2Array()
	for share in TICK:
		line.append(share * size)
	var wide := size.y * TICK_WIDE
	draw_polyline(line, TICK_COLOR, wide, true)
	for end in line:
		draw_circle(end, wide / 2.0, TICK_COLOR, true, -1.0, true)
