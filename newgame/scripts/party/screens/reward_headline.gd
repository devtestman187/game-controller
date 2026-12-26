## The card that says who won, at the top left of the screen: a sentence for each winner, side by side and in rows,
## as large as leaves every house and toy seen. One winner's sentence stands over two lines, or on one where two
## would cover something. A winner is always named: where no size fits so, the card takes all the free width; where
## that is not enough either, it stands at the least size over as little of the hands as it can, and moves off the
## corner where something that is never covered is there. Only where no place is free of that is there no card.
extends Panel

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Limits := preload("res://scripts/limits.gd")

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

## So many sizes are tried in one picture: eight sentences take about half a millisecond a size on a PC.
const SIZES_A_PICTURE := 6
## The places a card that must move is tried at lie this far apart, in safe heights: fine enough to find the sky
## between two toys, and few enough for one picture.
const MOVE_STEP := 0.04

var lines: Array[Label] = []
## A begin() whose size is not yet found; the card is not to be shown while it is.
var searching := false
## The sizes tried since the last begin() or write().
var tries := 0

## What the search was asked, and the size it tries next.
var _said: PackedStringArray = []
var _names: PackedStringArray = []
## What is left seen, and of that what may be covered last of all and what never.
var _taken: Array[Rect2] = []
var _hands: Array[Rect2] = []
var _never: Array[Rect2] = []
## Where a card may stand: the safe area from the corner's margins in.
var _room := Rect2()
var _safe_high := 0.0
var _most_wide := 0.0
var _px := 0
## The largest size that fits only wider than _most_wide, with its columns and split; size 0 while none has.
var _wide := Vector3i.ZERO


func _init() -> void:
	name = "WonCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if searching:
		_try(SIZES_A_PICTURE)


## Writes `said`, a sentence a winner, each starting with its name in `names`, at once. `taken` are the parts of the
## picture that the card never covers, `hands` those it covers only where there is no other way to name the winners.
func write(said: PackedStringArray, names: PackedStringArray, area: Rect2, taken: Array[Rect2],
		hands: Array[Rect2] = []) -> void:
	begin(said, names, area, taken, hands)
	while searching:
		_try(SIZES_A_PICTURE)
	visible = not lines.is_empty()


## write() over several pictures, so that none takes long: the card is unseen, and left so, until its size is found
## and the caller shows it.
func begin(said: PackedStringArray, names: PackedStringArray, area: Rect2, taken: Array[Rect2],
		hands: Array[Rect2] = []) -> void:
	_clear_lines()
	visible = false
	tries = 0
	searching = not said.is_empty()
	if not searching:
		return
	for i in said.size():
		var line := Parts.line("Words%d" % i, said[i])
		add_child(line)
		lines.append(line)
	_said = said
	_names = names
	_never = taken
	_hands = hands
	_taken = taken + hands
	_wide = Vector3i.ZERO
	_safe_high = area.size.y
	var side := area.size.x * Parts.CORNER_SIDE
	_room = area.grow_individual(-side, -_safe_high * Parts.CORNER_TOP, -side, 0.0)
	position = _room.position
	add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(_safe_high), _safe_high))
	_most_wide = area.size.x * ONE_WIDE
	if said.size() > 1:
		_most_wide = _safe_high * MANY_WIDE
	_px = int(_safe_high * TEXT_MOST)


# The next `count` sizes, largest first; ends the search where one fits or the least did not.
func _try(count: int) -> void:
	var least := int(_safe_high * TEXT_LEAST)
	for n in count:
		_size_text(_px)
		tries += 1
		for layout in _layouts():
			_arrange(layout)
			var card := Rect2(position, size)
			if _meets(card, _taken):
				continue
			if size.x <= _most_wide:
				searching = false
				return
			if _wide.x == 0 and _room.encloses(card):
				_wide = Vector3i(_px, layout.x, layout.y)
		if _px <= least:
			_fall_back()
			searching = false
			return
		_px = maxi(_px - STEP_PX, least)


# The ways to set the sentences at one size, as (columns, 1 where one winner's stands over two lines), best first.
func _layouts() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for columns in range(_said.size(), ceili(float(_said.size()) / MOST_ROWS) - 1, -1):
		if _said.size() == 1:
			out.append(Vector2i(columns, 1))
		out.append(Vector2i(columns, 0))
	return out


func _arrange(layout: Vector2i) -> void:
	if layout.y == 1:
		lines[0].text = _names[0] + "\n" + _said[0].trim_prefix(_names[0] + " ")
	else:
		lines[0].text = _said[0]
	_lay(layout.x, _safe_high * CARD_PAD)


# No size fits the card's usual width: the largest that fits a wider one, else the least size over some hands, at the
# corner or else wherever it must go. The lines are at the least size when this is called. More winners than a party
# has players get no card instead.
func _fall_back() -> void:
	if _said.size() > Limits.PARTY_PLAYERS:
		_clear_lines()
		return
	if _wide.x > 0:
		_size_text(_wide.x)
		_arrange(Vector2i(_wide.y, _wide.z))
		return
	var corner: Array[Vector2] = [_room.position]
	if not _take_best(corner) and not _take_best(_places()):
		_clear_lines()


# Row by row from the corner.
func _places() -> Array[Vector2]:
	var step := _safe_high * MOVE_STEP
	var out: Array[Vector2] = []
	for row in ceili(_room.size.y / step):
		for column in ceili(_room.size.x / step):
			out.append(_room.position + Vector2(column, row) * step)
	return out


# Of every layout at every one of `places` that is in the room and clear of what is never covered, takes the one over
# the least of the hands, the first of equals; false where there is none.
func _take_best(places: Array[Vector2]) -> bool:
	var least := INF
	var best := Vector2i.ZERO
	var best_at := Vector2.ZERO
	for layout in _layouts():
		_arrange(layout)
		for at in places:
			var card := Rect2(at, size)
			if not _room.encloses(card) or _meets(card, _never):
				continue
			var covered := 0.0
			for hand in _hands:
				covered += card.intersection(hand).get_area()
			if covered < least:
				least = covered
				best = layout
				best_at = at
			if least <= 0.0:
				break
		if least <= 0.0:
			break
	if least == INF:
		return false
	_arrange(best)
	position = best_at
	return true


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


static func _meets(card: Rect2, parts: Array[Rect2]) -> bool:
	return parts.any(func(part: Rect2) -> bool: return card.intersects(part))
