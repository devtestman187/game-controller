## The star before a player's points, drawn so that no font needs the sign. Its ink edge keeps it clear on white.
extends Control

const Style := preload("res://scripts/style.gd")

const FILL := Color("#f2a900")
const POINTS := 5
## The inner corners' share of the outer radius, and the edge's share of the box.
const INNER := 0.48
const EDGE_SHARE := 0.05


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var radius := minf(size.x, size.y) * 0.5 - size.y * EDGE_SHARE
	var line := PackedVector2Array()
	for i in POINTS * 2:
		var out := radius if i % 2 == 0 else radius * INNER
		line.append(size * 0.5 + Vector2.from_angle(-PI / 2.0 + PI * i / POINTS) * out)
	draw_colored_polygon(line, FILL)
	line.append(line[0])
	draw_polyline(line, Style.INK, size.y * EDGE_SHARE, true)
