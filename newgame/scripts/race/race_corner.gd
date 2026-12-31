## The round corner button of the race for one: two bars for "Pause", an arrow for "Back". It keeps the button, its name
## and what a press does; only its look and its box change.
extends RefCounted

enum Kind { PAUSE, BACK }

const Style := preload("res://scripts/style.gd")

## The button's side as a share of the safe height, and the least it may be for a child's finger: smaller on a safe
## height under LOW_PX, the smallest phones.
const SIDE := 0.12
const LEAST_PX := 56.0
const LOW_LEAST_PX := 48.0
const LOW_PX := 400.0
const MARGIN := 0.02
## The ring's width and the shadow's drop, as shares of the side.
const RING := 0.08
const DROP := 0.08
const NAME := "RoundMark"


## The least a corner button may be on a safe area this high, round or not.
static func least_px(safe_high_px: float) -> float:
	return LOW_LEAST_PX if safe_high_px < LOW_PX else LEAST_PX


## Where the button stands: the top right corner of the safe area.
static func rect(safe: Rect2) -> Rect2:
	var side := ceilf(maxf(least_px(safe.size.y), safe.size.y * SIDE))
	var margin := safe.size.y * MARGIN
	return Rect2(safe.end.x - side - margin, safe.position.y + margin, side, side)


static func make_round(button: Button, where: Rect2, kind: Kind) -> void:
	var side := where.size.x
	button.text = ""
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, _box(side, Style.CARD, Style.INK))
	button.add_theme_stylebox_override("focus", _box(side, Color(Style.CARD, 0.0), Style.ACCENT))
	var mark := button.get_node_or_null(NAME) as Control
	if mark == null:
		mark = Control.new()
		mark.name = NAME
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.set_anchors_preset(Control.PRESET_FULL_RECT)
		mark.draw.connect(_draw_mark.bind(mark))
		button.add_child(mark)
	mark.set_meta("kind", kind)
	mark.queue_redraw()
	button.position = where.position
	button.size = where.size


static func _box(side: float, fill: Color, ring: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.draw_center = fill.a > 0.0
	box.border_color = ring
	box.set_border_width_all(maxi(3, roundi(side * RING)))
	box.set_corner_radius_all(floori(side / 2.0))
	box.corner_detail = 12
	if fill.a > 0.0:
		box.shadow_color = Color(Style.INK, 0.3)
		box.shadow_size = 3
		box.shadow_offset = Vector2(0, roundf(side * DROP))
	return box


static func _draw_mark(mark: Control) -> void:
	var side := mark.size.x
	if mark.get_meta("kind") == Kind.PAUSE:
		for left: float in [0.33, 0.55]:
			mark.draw_rect(Rect2(side * left, side * 0.3, side * 0.12, side * 0.4), Style.INK)
		return
	mark.draw_colored_polygon(PackedVector2Array([Vector2(side * 0.24, side * 0.5), Vector2(side * 0.5, side * 0.27),
		Vector2(side * 0.5, side * 0.41), Vector2(side * 0.76, side * 0.41), Vector2(side * 0.76, side * 0.59),
		Vector2(side * 0.5, side * 0.59), Vector2(side * 0.5, side * 0.73)]), Style.INK)
