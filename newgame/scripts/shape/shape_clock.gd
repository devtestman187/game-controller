## The clock card: the time left, and in the last seconds a red card with a thick edge that pulses.
extends Panel

const Style := preload("res://scripts/style.gd")

const WARNING_BACK := Color("#b3261e")
## Shares of the card's height.
const FONT_SHARE := 0.62
const EDGE_SHARE := 0.05
const WARNING_EDGE_SHARE := 0.14
const CORNER_SHARE := 0.3
## The warning grows by this share and back once in this time.
const PULSE := 0.1
const PULSE_S := 1.0

var label := Style.label("", Style.number_font(), 16)

var _calm := StyleBoxFlat.new()
var _warning := StyleBoxFlat.new()
## What it shows now.
var _seconds := -1
var _card: StyleBoxFlat


func _init() -> void:
	_calm.bg_color = Style.CARD
	_calm.border_color = Style.INK
	_warning.bg_color = WARNING_BACK
	_warning.border_color = Style.INK
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)


## For a clock that lies over the picture. The warning stays solid: its white numbers need the red.
func see_through(alpha: float) -> void:
	_calm.bg_color.a = alpha


func place(rect: Rect2) -> void:
	position = rect.position
	size = rect.size
	pivot_offset = rect.size / 2.0
	label.add_theme_font_size_override("font_size", roundi(rect.size.y * FONT_SHARE))
	label.size = rect.size
	for box: StyleBoxFlat in [_calm, _warning]:
		box.set_corner_radius_all(roundi(rect.size.y * CORNER_SHARE))
	_calm.set_border_width_all(maxi(2, roundi(rect.size.y * EDGE_SHARE)))
	_warning.set_border_width_all(roundi(rect.size.y * WARNING_EDGE_SHARE))


static func text_of(seconds: int) -> String:
	return "%d:%02d" % [floori(seconds / 60.0), seconds % 60]


## A second that has begun still counts, so 0:00 shows only when the time is up.
func show_time(left_s: float, warning: bool, time_s: float) -> void:
	var seconds := ceili(left_s)
	if seconds != _seconds:
		_seconds = seconds
		label.text = text_of(seconds)
	var card := _warning if warning else _calm
	# The engine tells the card and its label of a new theme with every override, also of the same.
	if card != _card:
		_card = card
		label.add_theme_color_override("font_color", Style.CARD if warning else Style.INK)
		add_theme_stylebox_override("panel", card)
	scale = Vector2.ONE * (1.0 + (PULSE * (0.5 + 0.5 * sin(TAU * time_s / PULSE_S)) if warning else 0.0))
