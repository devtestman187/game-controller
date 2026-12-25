## A choice's picture of its colors: round corners and a smooth ink line round it, like the cards of the page.
extends Control

const Style := preload("res://scripts/style.gd")

## The points of one round corner, enough to look round at the largest size.
const CORNER_STEPS := 8

var _texture: Texture2D
var _radius := 0.0
var _edge := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false


## Shows it, from now on.
func show_picture(texture: Texture2D) -> void:
	_texture = texture
	visible = true
	queue_redraw()


## The corners' radius and the line's width, in px.
func shape(radius: float, edge: float) -> void:
	_radius = radius
	_edge = edge
	queue_redraw()


func _draw() -> void:
	if _texture == null or size.x <= _radius * 2.0 or size.y <= _radius * 2.0:
		return
	var points := PackedVector2Array()
	var centers: Array[Vector2] = [size - Vector2(_radius, _radius), Vector2(_radius, size.y - _radius),
		Vector2(_radius, _radius), Vector2(size.x - _radius, _radius)]
	for corner in centers.size():
		for step in CORNER_STEPS + 1:
			var angle := (corner + float(step) / CORNER_STEPS) * PI / 2.0
			points.append(centers[corner] + Vector2.from_angle(angle) * _radius)
	var spots := PackedVector2Array()
	for point in points:
		spots.append(point / size)
	draw_colored_polygon(points, Color.WHITE, spots, _texture)
	points.append(points[0])
	draw_polyline(points, Style.INK, _edge, true)
