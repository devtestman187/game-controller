## The card that says who won, at the top left of the screen: a sentence for each winner, side by side and in rows,
## as large as leaves every house and toy seen. One winner's sentence stands over two lines, or on one where two
## would cover something. Where even the least size covers something, there is no card.
extends Panel

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")

## Shares of the safe area's height: the words' most size, that of the board's title plate, their least (40 px of
## 1080; players are as young as 6) and the room around them on the card.
const TEXT_MOST := 0.08
const TEXT_LEAST := 40.0 / 1080.0
const CARD_PAD := 0.012
## The share of the safe area's width that one winner's card may take, which keeps it beside a close view's winner.
const ONE_WIDE := 0.45
## And the most for several winners' card, in safe heights as the words are, so that it stays a card at the top left
## and no banner across the sky: eight sentences in two rows are wider.
const MANY_WIDE := 1.1
## A young reader takes in no more lines than this at once.
const MOST_ROWS := 2
## The sizes tried between the most and the least go down by this much.
const STEP_PX := 2

var lines: Array[Label] = []


func _init() -> void:
	name = "WonCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Writes `said`, a sentence a winner, each starting with its name in `names`. `taken` are the parts of the picture
## that the card must leave seen; where no size does, nothing is written.
func write(said: PackedStringArray, names: PackedStringArray, area: Rect2, taken: Array[Rect2]) -> void:
	_clear_lines()
	visible = not said.is_empty()
	if said.is_empty():
		return
	for i in said.size():
		var line := Parts.line("Words%d" % i, said[i])
		add_child(line)
		lines.append(line)
	var high := area.size.y
	position = area.position + Vector2(area.size.x * Parts.CORNER_SIDE, high * Parts.CORNER_TOP)
	add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	var wide := area.size.x * ONE_WIDE
	if said.size() > 1:
		wide = high * MANY_WIDE
	var least := int(high * TEXT_LEAST)
	var px := int(high * TEXT_MOST)
	while true:
		_size_text(px)
		for columns in range(said.size(), ceili(float(said.size()) / MOST_ROWS) - 1, -1):
			for split: bool in ([true, false] if said.size() == 1 else [false]):
				if split:
					lines[0].text = names[0] + "\n" + said[0].trim_prefix(names[0] + " ")
				else:
					lines[0].text = said[0]
				_lay(columns, high * CARD_PAD)
				if size.x <= wide and _clear(taken):
					return
		if px <= least:
			break
		px = maxi(px - STEP_PX, least)
	_clear_lines()
	visible = false


func _clear_lines() -> void:
	for line in lines:
		remove_child(line)
		line.free()
	lines.clear()


# Once for each size tried: writing is measured anew after every change.
func _size_text(px: int) -> void:
	for line in lines:
		line.add_theme_font_size_override("font_size", px)


# The sentences row by row in `columns` columns, each as wide as its widest.
func _lay(columns: int, pad: float) -> void:
	var widths: Array[float] = []
	widths.resize(columns)
	widths.fill(0.0)
	var high := 0.0
	for i in lines.size():
		var least := lines[i].get_minimum_size()
		widths[i % columns] = maxf(widths[i % columns], least.x)
		high = maxf(high, least.y)
	var left := pad
	for column in columns:
		for i in range(column, lines.size(), columns):
			lines[i].size = Vector2(widths[column], high)
			lines[i].position = Vector2(left, pad + floori(float(i) / columns) * high)
		left += widths[column] + pad * 2.0
	size = Vector2(left - pad, pad * 2.0 + ceili(float(lines.size()) / columns) * high)


func _clear(taken: Array[Rect2]) -> bool:
	var card := Rect2(position, size)
	return not taken.any(func(part: Rect2) -> bool: return card.intersects(part))
