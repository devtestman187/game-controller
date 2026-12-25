## The writing on one house's foundation: the name, the star count beside a gold star and the ready tick, or the
## game's words for an away player. White with an ink edge on a plate of the player's color, darkened so that white
## reads on every one of them.
extends Control

const Style := preload("res://scripts/style.gd")
const Star := preload("res://scripts/town/town_star.gd")
const PlayerMark := preload("res://scripts/party/screens/player_mark.gd")
const AwaySign := preload("res://scripts/party/screens/away_sign.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")

## The ink edge and the room between two things, as shares of the text's size.
const EDGE_SHARE := 0.3
const GAP_SHARE := 0.22
## How far the plate is darkened from the player's color: white on the lightest one (yellow) still stands out.
const PLATE_DARK := 0.6

var _plate := Panel.new()
var _fill := StyleBoxFlat.new()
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
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_theme_stylebox_override("panel", _fill)
	_away.text = (AwaySign.WORDS % "").strip_edges()
	# The plate first: it is drawn behind the rest.
	for part: Control in [_plate, _name, _count, _away, _star, _tick]:
		add_child(part)


func say(lot: ViewLot) -> void:
	_fill.bg_color = lot.look.ink().darkened(PLATE_DARK)
	_name.text = lot.name
	_count.text = str(lot.points)
	_away.visible = not lot.here
	_count.visible = lot.here
	_star.visible = lot.here
	_tick.visible = lot.ready and lot.here


## The name's width with text of `px`.
func name_wide(px: int) -> float:
	return ceilf(_title.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + ceilf(px * EDGE_SHARE)


## The width of all of it in one row.
func row_wide(px: int) -> float:
	_dress(px)
	return _name.size.x + px * GAP_SHARE * 2.0 + _wide_of(_second(), px)


## Lays it out with text of `px`, the count beside the name or (`two_rows`) under it, and takes that size.
func arrange(px: int, two_rows: bool) -> void:
	_dress(px)
	var second := _second()
	var second_wide := _wide_of(second, px)
	# The number's line is higher than the name's: a row is as high as the higher one, so that no box reaches into
	# the next row.
	var line := maxf(_name.size.y, _count.size.y)
	var down := roundf((line - _name.size.y) * 0.5)
	if two_rows:
		size = Vector2(maxf(_name.size.x, second_wide), line * 2.0)
		_name.position = Vector2(roundf((size.x - _name.size.x) * 0.5), down)
	else:
		size = Vector2(_name.size.x + px * GAP_SHARE * 2.0 + second_wide, line)
		_name.position = Vector2(0, down)
	var x := roundf((size.x - second_wide) * 0.5) if two_rows else size.x - second_wide
	var y := line if two_rows else 0.0
	for part in second:
		var mark := not part is Label
		if mark:
			part.size = Vector2(px, px)
		part.position = Vector2(x, roundf(y + (line - part.size.y) * 0.5))
		x += part.size.x + roundf(px * GAP_SHARE)
	# Around all that shows: the number's line may be higher than the name's.
	var around := _name.get_rect()
	for part in second:
		around = around.merge(part.get_rect())
	_plate.position = around.position
	_plate.size = around.size
	_tick.show_mark(PlayerMark.Mark.READY)
	_star.queue_redraw()


func _second() -> Array[Control]:
	if _away.visible:
		return [_away]
	var out: Array[Control] = [_star, _count]
	if _tick.visible:
		out.append(_tick)
	return out


func _wide_of(parts: Array[Control], px: int) -> float:
	var out := roundf(px * GAP_SHARE) * (parts.size() - 1)
	for part in parts:
		out += part.size.x if part is Label else float(px)
	return out


func _dress(px: int) -> void:
	for label: Label in [_name, _count, _away]:
		label.add_theme_font_size_override("font_size", px)
		label.add_theme_constant_override("outline_size", ceili(px * EDGE_SHARE))
		label.size = label.get_minimum_size()


static func _white(font: Font) -> Label:
	var out := Style.label("", font, 1)
	out.add_theme_color_override("font_color", Color.WHITE)
	out.add_theme_color_override("font_outline_color", Style.INK)
	return out
