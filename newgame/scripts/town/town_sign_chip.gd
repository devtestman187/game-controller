## A small sign of one or two words: "+2", or "away".
extends Panel

const Style := preload("res://scripts/style.gd")

## Room and edge as shares of the text's size.
const PAD_SIDE := 0.3
const PAD_HIGH := 0.08
const EDGE := 0.1

var _text := Style.label("", Style.number_font(), 1)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.name = "Text"
	add_child(_text)


## Gives `label` text of `px` and makes it just as big. A label keeps its old smallest size until the next frame and
## would stay as large as its last, larger text, so it is told to measure again first.
static func fit_at(label: Label, px: int) -> void:
	label.add_theme_font_size_override("font_size", px)
	label.get_line_count()
	label.update_minimum_size()
	Style.fit(label)


func set_words(words: String, px: int) -> void:
	_text.text = words
	fit_at(_text, px)
	_text.position = Vector2(roundf(px * PAD_SIDE), ceilf(px * PAD_HIGH))
	size = _text.size + _text.position * 2.0
	var box := StyleBoxFlat.new()
	box.bg_color = Style.PAPER
	box.border_color = Style.INK
	box.set_border_width_all(maxi(1, roundi(px * EDGE)))
	box.set_corner_radius_all(roundi(size.y * 0.5))
	add_theme_stylebox_override("panel", box)
