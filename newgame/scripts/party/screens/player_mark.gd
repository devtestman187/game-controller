## The ready tick or the crown, drawn so that no font needs the sign.
extends Control

const Style := preload("res://scripts/style.gd")
const RowPlayer := preload("res://scripts/party/screens/row_player.gd")

const TICK_COLOR := Color("#2f8f3a")
const CROWN_COLOR := Color("#f2c230")
## Both shapes as shares of the square they are drawn in.
const TICK: Array[Vector2] = [Vector2(0.14, 0.55), Vector2(0.4, 0.8), Vector2(0.86, 0.22)]
const CROWN: Array[Vector2] = [Vector2(0.08, 0.84), Vector2(0.04, 0.2), Vector2(0.3, 0.46), Vector2(0.5, 0.12),
	Vector2(0.7, 0.46), Vector2(0.96, 0.2), Vector2(0.92, 0.84)]
const TICK_WIDE := 0.18
const CROWN_EDGE := 0.04
## The crown on a head, as shares of the head picture's side: its width and height, and how far down the picture its
## foot lies (the head's top is 0.23 down).
const CROWN_WIDE := 1.05
const CROWN_HIGH := 0.75
const CROWN_FOOT := 0.26

## READY or CROWN; set it with show_mark.
var mark := RowPlayer.Mark.NONE


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Where a crown goes that is worn by the square head picture `face`.
static func crown_on(face: Rect2) -> Rect2:
	var side := face.size.x
	var box := Vector2(side * CROWN_WIDE, side * CROWN_HIGH)
	var foot := face.position.y + side * CROWN_FOOT
	return Rect2(Vector2(face.get_center().x - box.x / 2.0, foot - box.y * CROWN[0].y), box)


func show_mark(what: RowPlayer.Mark) -> void:
	mark = what
	queue_redraw()


func _draw() -> void:
	if mark == RowPlayer.Mark.READY:
		var line := _scaled(TICK)
		var wide := size.y * TICK_WIDE
		draw_polyline(line, TICK_COLOR, wide, true)
		for end in line:
			draw_circle(end, wide / 2.0, TICK_COLOR, true, -1.0, true)
	elif mark == RowPlayer.Mark.CROWN:
		var shape := _scaled(CROWN)
		draw_colored_polygon(shape, CROWN_COLOR)
		shape.append(shape[0])
		draw_polyline(shape, Style.INK, size.y * CROWN_EDGE, true)


func _scaled(shares: Array[Vector2]) -> PackedVector2Array:
	var out := PackedVector2Array()
	for share in shares:
		out.append(share * size)
	return out
