## The buttons at the foot of Settings: the picture switches, "Data sharing" on a big screen, and "Credits" at the end.
extends RefCounted

const Parts := preload("res://scripts/party/screens/party_parts.gd")

## Shares of the safe area: the gaps between buttons and between rows, the sides, and the words' height.
const COLUMN_GAP := 0.03
const GAP := 0.025
const SIDE := 0.03
const TEXT := 0.05
## The least room between a switch's words and each of its sides, as a share of its width.
const ROOM := 0.04
## A switch on a big screen, and "Credits", whose word is short: shares of the safe width.
const WIDE := 0.4
const CREDITS_WIDE := 0.14


## The switches' rows with "Credits" at the end of the last, so that it adds no row where there is another button.
static func rows(shown: Array[Button], share: Button, credits: Button, phone: bool) -> Array[Array]:
	var out := Parts.switch_rows(shown.duplicate(), share, phone)
	if out.is_empty():
		out.append([credits])
	else:
		out[-1].append(credits)
	return out


## The rows one under another, each centered; `first` gives the first row's top and every row's height. A phone's
## switches fill the line beside "Credits".
static func lay_out(rows_shown: Array[Array], credits: Button, area: Rect2, first: Vector2, phone: bool) -> void:
	var top := first.x
	var high := first.y
	var gap := area.size.x * COLUMN_GAP
	var step := high + area.size.y * GAP
	for i in rows_shown.size():
		var row: Array = rows_shown[i]
		var narrow := area.size.x * CREDITS_WIDE if row.has(credits) else 0.0
		var others := row.size() - (1 if row.has(credits) else 0)
		var room := area.size.x * (1.0 - SIDE * 2.0) - gap * (row.size() - 1) - narrow
		var wide := room / maxi(others, 1)
		if not phone:
			wide = minf(wide, area.size.x * WIDE)
		var left := area.get_center().x - (wide * others + narrow + gap * (row.size() - 1)) / 2.0
		for b: Button in row:
			var own := narrow if b == credits else wide
			Parts.place(b, Rect2(Vector2(left, top + step * i), Vector2(own, high)), TEXT, area)
			left += own + gap


## One text size for all of them: the largest, up to px, that leaves each one room for its longest words.
static func fit(buttons: Array[Button], longest: PackedStringArray, px: int) -> void:
	for i in buttons.size():
		var font := buttons[i].get_theme_font("font")
		while px > 1 and font.get_string_size(longest[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x \
				> buttons[i].size.x * (1.0 - ROOM * 2.0):
			px -= 1
	for b in buttons:
		b.add_theme_font_size_override("font_size", px)
