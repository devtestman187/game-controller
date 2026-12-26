## A folder tab's paper: round top corners, sides that lean a little, an ink edge. The open one's paper reaches down
## over the sheet's edge, so that the tab and the sheet are one piece.
extends Control

const Style := preload("res://scripts/style.gd")

## How far each side leans in from the foot to the top, as a share of the height.
const LEAN := 0.09
## Points of one rounded corner.
const CORNER_POINTS := 8

var fill := Style.CARD
var _edge := 1.0
var _radius := 1.0
var _open := false


## `edge` is the ink line's width and `radius` the corners', in pixels.
func shape(edge: float, radius: float, open: bool) -> void:
	_edge = edge
	_radius = radius
	_open = open
	queue_redraw()


## From the foot's left over the two top corners to the foot's right.
func outline(foot: float) -> PackedVector2Array:
	var lean := size.y * LEAN
	var radius := minf(_radius * 1.4, size.y / 2.0)
	var out := PackedVector2Array([Vector2(0.0, foot)])
	_corner(out, Vector2(0.0, size.y), Vector2(lean, 0.0), Vector2(size.x - lean, 0.0), radius)
	_corner(out, Vector2(lean, 0.0), Vector2(size.x - lean, 0.0), Vector2(size.x, size.y), radius)
	out.append(Vector2(size.x, foot))
	return out


func _draw() -> void:
	# One edge's width past the sheet's own line, so that the open tab leaves no trace of it.
	var line := outline(size.y + _edge * 1.6 if _open else size.y)
	draw_colored_polygon(line, fill)
	draw_polyline(line, Style.INK, _edge, true)


# A curve that rounds the corner at `at`, between the lines to `from` and to `to`.
static func _corner(out: PackedVector2Array, from: Vector2, at: Vector2, to: Vector2, radius: float) -> void:
	var start := at.move_toward(from, radius)
	var end := at.move_toward(to, radius)
	for i in CORNER_POINTS + 1:
		var share := float(i) / CORNER_POINTS
		out.append(start.lerp(at, share).lerp(at.lerp(end, share), share))
