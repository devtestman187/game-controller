## The big 3, 2, 1 on a card over the middle of the board.
extends Panel

const Style := preload("res://scripts/style.gd")

## The card's side as a share of the board's height, and its number and corners as shares of the side.
const SIDE_SHARE := 0.45
const FONT_SHARE := 0.7
const CORNER_SHARE := 0.25
const EDGE_SHARE := 0.04

var label := Style.label("", Style.number_font(), 16)

var _box := StyleBoxFlat.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.bg_color = Style.CARD
	_box.border_color = Style.INK
	add_theme_stylebox_override("panel", _box)
	label.name = "CountNumber"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)


func place(board: Rect2) -> void:
	var side := board.size.y * SIDE_SHARE
	size = Vector2.ONE * side
	position = board.get_center() - size / 2.0
	_box.set_corner_radius_all(roundi(side * CORNER_SHARE))
	_box.set_border_width_all(maxi(2, roundi(side * EDGE_SHARE)))
	label.add_theme_font_size_override("font_size", roundi(side * FONT_SHARE))
	label.size = size


func show_number(number: int) -> void:
	label.text = str(number)
