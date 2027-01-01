## One round on-screen button, with a word or with a turning arrow. It only shows: shape_touch decides what a finger
## does.
extends Panel

const Style := preload("res://scripts/style.gd")

const ICON_COLOR := Style.INK
## The face while a finger is on it.
const DOWN_BACK := Color("#f2c230")
## How opaque the face is where the button lies over the picture: at rest, and with a finger on it.
const SEE_ALPHA := 0.5
const HELD_ALPHA := 0.85
## Shares of the button's width.
const EDGE_SHARE := 0.05
const FONT_SHARE := 0.3
const ARROW_RADIUS_SHARE := 0.25
const ARROW_WIDTH_SHARE := 0.1
const ARROW_HEAD_SHARE := 0.17
## The arrow's arc, clockwise on screen from the right: most of a circle, open at the top right for the head.
const ARC_FROM_DEG := -20.0
const ARC_TO_DEG := 250.0
const ARC_POINTS := 24

var label := Style.label("", Style.title_font(), 16)
var icon_color := ICON_COLOR
## 1 shows a clockwise arrow, -1 a counter-clockwise one, 0 none.
var turn := 0

var _up := _box(Style.CARD)
var _down := _box(DOWN_BACK)
## The one it shows now.
var _face: StyleBoxFlat


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
	set_down(false)


func place(rect: Rect2) -> void:
	position = rect.position
	size = rect.size
	label.add_theme_font_size_override("font_size", roundi(rect.size.x * FONT_SHARE))
	label.size = rect.size
	for box: StyleBoxFlat in [_up, _down]:
		box.set_corner_radius_all(roundi(rect.size.x / 2.0))
		box.set_border_width_all(maxi(2, roundi(rect.size.x * EDGE_SHARE)))
	queue_redraw()


## For a button that lies over the picture; its outline and word stay solid.
func see_through() -> void:
	_up.bg_color.a = SEE_ALPHA
	_down.bg_color.a = HELD_ALPHA


## Asked each picture; the engine tells the button and its label of a new theme with every override, also of the same.
func set_down(down: bool) -> void:
	var face := _down if down else _up
	if face != _face:
		_face = face
		add_theme_stylebox_override("panel", face)


func _draw() -> void:
	if turn == 0:
		return
	# The counter-clockwise arrow is the clockwise one in a mirror.
	draw_set_transform(Vector2(size.x / 2.0, size.y / 2.0), 0.0, Vector2(turn, 1))
	var radius := size.x * ARROW_RADIUS_SHARE
	var end := deg_to_rad(ARC_TO_DEG)
	draw_arc(Vector2.ZERO, radius, deg_to_rad(ARC_FROM_DEG), end, ARC_POINTS, icon_color,
		size.x * ARROW_WIDTH_SHARE, true)
	var out := Vector2.from_angle(end)
	var head := size.x * ARROW_HEAD_SHARE
	draw_colored_polygon(PackedVector2Array([out * (radius - head), out * (radius + head),
		out * radius + out.orthogonal() * -head * 1.4]), icon_color)


static func _box(back: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = back
	box.border_color = Style.INK
	return box
