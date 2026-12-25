## A card under one line of words, as wide as the words, so that they are read over a picture. It goes into the tree
## just before its line, and shows and hides with it.
extends Panel

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Style := preload("res://scripts/style.gd")

## The safe height, for the frame and the corners; set when the page is laid out.
var high := 0.0

var _line: Label


func _init(line: Label) -> void:
	_line = line
	name = "%sCard" % line.name
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	line.visibility_changed.connect(fit)
	line.resized.connect(fit)
	# Drawn again when its words change.
	line.draw.connect(fit)


func fit() -> void:
	visible = _line.visible and _line.text != ""
	if not visible or high <= 0.0:
		return
	var px := _line.get_theme_font_size("font_size")
	# One letter size of air, shared by both sides.
	var wide := _line.get_theme_font("font").get_string_size(_line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + px
	add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	size = Vector2(wide, _line.size.y)
	position = _line.position + Vector2((_line.size.x - wide) / 2.0, 0.0)
