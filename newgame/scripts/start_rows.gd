## Where the start page's buttons go, row by row, and how arrows and Tab move between them.
extends RefCounted

const Limits := preload("res://scripts/limits.gd")
const Style := preload("res://scripts/style.gd")
## Rows of buttons, as shares of the safe height: from under the title to above the hint.
const ROWS_TOP := 0.26
const ROWS_SPACE := 0.6
## The widest spacing, for a page with few rows; a row is its spacing less the gap.
const ROW_PITCH := 0.19
const ROW_GAP := 0.02
const ROW_HIGH := 0.16
## Two columns, so the scene rows and the toggles fit on a phone: shares of the safe width.
const COLUMN_WIDE := 0.44
const COLUMN_GAP := 0.02
## The text is this share of the safe height, and never more than a column's width takes of the longest words.
const TEXT_HIGH := 0.07
const WIDE_PER_TEXT := 13.0


## The page's own "Back": its least height (a finger's), and its width, top and left as shares of the safe area. It
## stands left of the title and above the rows.
const BACK_LEAST_PX := 56.0
const BACK_HIGH := 0.12
const BACK_WIDE := 0.18
const BACK_EDGE := 0.02


static func back_button() -> Button:
	var b := Style.button("Back")
	b.name = "BackToTitle"
	return b


## Places these rows of buttons in the safe area, `back` above them, and links their focus.
static func lay(rows: Array[Array], area: Rect2, back: Button) -> void:
	var pitch := minf(ROW_PITCH, ROWS_SPACE / rows.size())
	var high := area.size.y
	var wide := area.size.x * COLUMN_WIDE
	var text_size := int(minf(high * TEXT_HIGH, wide / WIDE_PER_TEXT))
	var tall := maxf(high * minf(ROW_HIGH, pitch - ROW_GAP), Limits.MIN_TOUCH_PX)
	for r in rows.size():
		# A row with one button has it in the middle.
		var count: int = rows[r].size()
		var left := (area.size.x - wide * count - area.size.x * COLUMN_GAP * (count - 1)) / 2.0
		for c in count:
			var b: Button = rows[r][c]
			b.add_theme_font_size_override("font_size", text_size)
			b.size = Vector2(wide, tall)
			b.position = area.position + Vector2(left + (wide + area.size.x * COLUMN_GAP) * c,
				high * (ROWS_TOP + pitch * r))
	_link_focus(rows)
	_place_back(back, area, text_size)
	_link_back(back, rows)


static func _place_back(back: Button, area: Rect2, text_size: int) -> void:
	back.add_theme_font_size_override("font_size", text_size)
	back.size = Vector2(area.size.x * BACK_WIDE, maxf(area.size.y * BACK_HIGH, BACK_LEAST_PX))
	# On whole px, or the height can come out a hair under the least.
	back.position = (area.position + area.size * BACK_EDGE).ceil()


# Up from the first row, and Shift-Tab from the first button, reach Back; it leads down to the first button.
static func _link_back(back: Button, rows: Array[Array]) -> void:
	var first: Button = rows[0][0]
	var last: Button = rows[-1][-1]
	for b: Button in rows[0]:
		b.focus_neighbor_top = b.get_path_to(back)
	first.focus_previous = first.get_path_to(back)
	last.focus_next = last.get_path_to(back)
	back.focus_neighbor_left = NodePath(".")
	back.focus_neighbor_right = NodePath(".")
	back.focus_neighbor_top = NodePath(".")
	back.focus_neighbor_bottom = back.get_path_to(first)
	back.focus_next = back.get_path_to(first)
	back.focus_previous = back.get_path_to(last)


# Arrows move by row and column and stop at the edges; Tab goes through them all in reading order.
static func _link_focus(rows: Array[Array]) -> void:
	var all: Array[Button] = []
	for row: Array in rows:
		all.append_array(row)
	for r in rows.size():
		for c in rows[r].size():
			var b: Button = rows[r][c]
			var above: Array = rows[maxi(r - 1, 0)]
			var below: Array = rows[mini(r + 1, rows.size() - 1)]
			b.focus_neighbor_left = b.get_path_to(rows[r][maxi(c - 1, 0)])
			b.focus_neighbor_right = b.get_path_to(rows[r][mini(c + 1, rows[r].size() - 1)])
			b.focus_neighbor_top = b.get_path_to(b if r == 0 else above[mini(c, above.size() - 1)])
			b.focus_neighbor_bottom = b.get_path_to(b if r == rows.size() - 1 else below[mini(c, below.size() - 1)])
			var i := all.find(b)
			b.focus_next = b.get_path_to(all[(i + 1) % all.size()])
			b.focus_previous = b.get_path_to(all[i - 1])
