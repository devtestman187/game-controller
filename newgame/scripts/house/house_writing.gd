## The writing of one house: the name, and the star count beside a gold star and the ready tick, or the game's words
## for an away player; together on the foundation, or the count on the foundation and the name below it. White with an
## ink edge on a plate of the player's color, darkened so that white reads on every one of them.
extends Control

const Style := preload("res://scripts/style.gd")
const Star := preload("res://scripts/town/town_star.gd")
const PlayerMark := preload("res://scripts/party/screens/player_mark.gd")
const AwaySign := preload("res://scripts/party/screens/away_sign.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")

## The ink edge and the room between two things, as shares of the text's size.
const EDGE_SHARE := 0.3
const GAP_SHARE := 0.22
## The room left and right of the text on a name's plate, shares of the text's size: the most where the plate then
## stays on its foundation's width, else the least, as long names fill the room of two houses.
const PAD_SHARE := 0.25
const PAD_LEAST_SHARE := 0.1
## A plate's corners are round by this share of its height.
const ROUND_SHARE := 1.0 / 3.0
## How far the plate is darkened from the player's color: white on the lightest one (yellow) still stands out.
const PLATE_DARK := 0.6

## The foundation's width as seen, which the room beside the text keeps a plate within.
var most_wide := INF

var _plate := Panel.new()
## The count's own plate on the foundation, when the name stands apart below it.
var _count_plate := Panel.new()
var _title := Style.title_font()
var _name := _white(_title)
var _count := _white(Style.number_font())
var _away := _white(_title)
var _star := Star.new()
var _tick := PlayerMark.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.name = "Name"
	_count.name = "Count"
	_away.name = "Away"
	_star.name = "Star"
	_tick.name = "Tick"
	_plate.name = "Plate"
	_count_plate.name = "CountPlate"
	for plate: Panel in [_plate, _count_plate]:
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_theme_stylebox_override("panel", StyleBoxFlat.new())
		plate.resized.connect(_shape.bind(plate))
	_away.text = (AwaySign.WORDS % "").strip_edges()
	# The plates first: they are drawn behind the rest.
	for part: Control in [_plate, _count_plate, _name, _count, _away, _star, _tick]:
		add_child(part)


func say(lot: ViewLot) -> void:
	for plate: Panel in [_plate, _count_plate]:
		(plate.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = lot.look.ink().darkened(PLATE_DARK)
	_name.text = lot.name
	_count.text = str(lot.points)
	_away.visible = not lot.here
	# Before the first game there is nothing to count.
	_count.visible = lot.here and not lot.unplayed
	_star.visible = _count.visible
	_tick.visible = lot.ready and lot.here


# Every plate's corners, here alone.
func _shape(plate: Panel) -> void:
	(plate.get_theme_stylebox("panel") as StyleBoxFlat).set_corner_radius_all(roundi(plate.size.y * ROUND_SHARE))


## The star count alone, as it is while the newest floors are still on their way.
func count(points: int) -> void:
	_count.text = str(points)


## The name's width on its plate with text of `px`.
func name_wide(px: int) -> float:
	var text := ceilf(_title.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + ceilf(px * EDGE_SHARE)
	return text + 2.0 * _pad(px, text)


## The size of all of it in one row.
func row_size(px: int) -> Vector2:
	var wide := _text_size(_name, px).x + _after_name(px)
	return Vector2(wide + 2.0 * _pad(px, wide), _line_high(px))


## The name's plate when it stands apart, with text of `px`.
func name_size(px: int) -> Vector2:
	var wide := ceilf(_title.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	return Vector2(wide + 2.0 * _pad(px, wide + ceilf(px * EDGE_SHARE)), ceilf(_title.get_height(px)))


## The plate of the count, or of the away words, when the name stands apart.
func mark_size(px: int) -> Vector2:
	var high := 0.0
	for part in _second():
		high = maxf(high, _text_size(part, px).y if part is Label else float(px))
	return Vector2(_wide_of(_second(), px) + 2.0 * roundf(px * GAP_SHARE), high)


## The count on the foundation, its plate's top middle at `mark_top`, and the name below, its plate's top left corner
## at `name_at`; all in the signs' places. Takes the size around both.
func split(name_px: int, mark_px: int, name_at: Vector2, mark_top: Vector2) -> void:
	var named := Rect2(name_at, name_size(name_px))
	var high := mark_size(mark_px)
	var mark := Rect2(Vector2(roundf(mark_top.x - high.x * 0.5), mark_top.y), high)
	var around := named.merge(mark)
	position = around.position
	size = around.size
	_plate.position = named.position - position
	_plate.size = named.size
	_dress_label(_name, name_px)
	_dress_label(_count, mark_px)
	_dress_label(_away, mark_px)
	_name.position = _plate.position + ((named.size - _name.size) * 0.5).round()
	_count_plate.visible = not _second().is_empty()
	_count_plate.position = mark.position - position
	_count_plate.size = mark.size
	var x := _count_plate.position.x + roundf(mark_px * GAP_SHARE)
	_put_second(Vector2(x, _count_plate.position.y), high.y, mark_px)


## Lays it out with text of `px`, the count beside the name or (`two_rows`) under it, and takes that size.
func arrange(px: int, two_rows: bool) -> void:
	_dress(px)
	_count_plate.visible = false
	var second := _second()
	var second_wide := _wide_of(second, px)
	# The number's line is higher than the name's: a row is as high as the higher one, so that no box reaches into
	# the next row.
	var line := _line_high(px)
	var down := roundf((line - _name.size.y) * 0.5)
	if two_rows:
		size = Vector2(maxf(_name.size.x, second_wide), line * 2.0)
		_name.position = Vector2(roundf((size.x - _name.size.x) * 0.5), down)
	else:
		size = Vector2(_name.size.x + _after_name(px), line)
		_name.position = Vector2(0, down)
	var x := roundf((size.x - second_wide) * 0.5) if two_rows else size.x - second_wide
	if second.is_empty() and two_rows:
		size.y = line
		_name.position = Vector2(0, down)
	_put_second(Vector2(x, line if two_rows else 0.0), line, px)
	# Around all that shows: the number's line may be higher than the name's.
	var around := _name.get_rect()
	for part in second:
		around = around.merge(part.get_rect())
	# The room beside the text is part of the size.
	var pad := _pad(px, size.x)
	for part: Control in [_name] + second:
		part.position.x += pad
	size.x += 2.0 * pad
	_plate.position = around.position
	_plate.size = around.size + Vector2(2.0 * pad, 0)


# The room at each side of `text` wide, in text of `px`.
func _pad(px: int, text: float) -> float:
	return clampf(floorf((most_wide - text) * 0.5), roundf(px * PAD_LEAST_SHARE), roundf(px * PAD_SHARE))


# The star, count and tick, or the away words, from `at` on in a row `line` px high, text of `px`.
func _put_second(at: Vector2, line: float, px: int) -> void:
	var x := at.x
	for part in _second():
		if not part is Label:
			part.size = Vector2(px, px)
		part.position = Vector2(x, roundf(at.y + (line - part.size.y) * 0.5))
		x += part.size.x + roundf(px * GAP_SHARE)
	_tick.show_mark(PlayerMark.Mark.READY)
	_star.queue_redraw()


func _second() -> Array[Control]:
	if _away.visible:
		return [_away]
	var out: Array[Control] = []
	if _count.visible:
		out = [_star, _count]
	if _tick.visible:
		out.append(_tick)
	return out


func _line_high(px: int) -> float:
	var named := _text_size(_name, px).y
	return maxf(named, _text_size(_count, px).y) if _count.visible or _away.visible else named


# What the row takes after the name: nothing when nothing stands there.
func _after_name(px: int) -> float:
	var second := _second()
	return 0.0 if second.is_empty() else px * GAP_SHARE * 2.0 + _wide_of(second, px)


func _wide_of(parts: Array[Control], px: int) -> float:
	var out := roundf(px * GAP_SHARE) * (parts.size() - 1)
	for part in parts:
		out += _text_size(part, px).x if part is Label else float(px)
	return out


func _dress(px: int) -> void:
	for label: Label in [_name, _count, _away]:
		_dress_label(label, px)


# A label's size with text of `px`, asked of the font: dressing a label for every size tried costs eight times as much.
static func _text_size(part: Control, px: int) -> Vector2:
	var label := part as Label
	return label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)


static func _dress_label(label: Label, px: int) -> void:
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_constant_override("outline_size", ceili(px * EDGE_SHARE))
	label.size = label.get_minimum_size()


static func _white(font: Font) -> Label:
	var out := Style.label("", font, 1)
	out.add_theme_color_override("font_color", Color.WHITE)
	out.add_theme_color_override("font_outline_color", Style.INK)
	return out
