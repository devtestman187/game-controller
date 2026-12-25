## The phone's one large card for its player on the board and at the end: the name, and under it the gold star and the
## points, edged in the player's color. It stands in place of the small card on the lot, which a phone never shows.
extends Panel

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Style := preload("res://scripts/style.gd")
const Star := preload("res://scripts/town/town_star.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## Shares of the safe height, over the floors of 0.06 (name) and 0.09 (star and points) for readers of 6.
const NAME_TEXT := 0.075
const NAME_LEAST := 0.062
const POINTS_TEXT := 0.11
const STAR_SIDE := 0.1
## Share of the safe width the name is held to; a long one shrinks, never under NAME_LEAST, and the card grows.
const NAME_WIDE := 0.24
## Room around the lines, and between the star and the points, as shares of the safe height.
const PAD := 0.025
const GAP := 0.015
## The colored edge, as a share of the safe height.
const EDGE := 0.014
## Where the card goes, as shares of the safe area: at the right, level with the toy, while it starts right of the
## newest reward (past RIGHT_CLEAR of the width); else, for a long name on a screen that is not wide, up at the left,
## over the toy's head. A champion's toy stands alone in the middle, so there the right is always clear.
const SIDE := 0.02
const RIGHT_TOP := 0.17
const RIGHT_CLEAR := 0.65
const LEFT_TOP := 0.02

var name_line := Parts.line("CardName", "")
var points_line := Parts.line("Points", "")
var star := Star.new()

var _color := 0
var _champion := false
var _area := Rect2()


func _init() -> void:
	name = "MyCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	star.name = "Star"
	for part: Control in [name_line, star, points_line]:
		add_child(part)


## The safe area in the page's coordinates.
func lay_out(area: Rect2) -> void:
	_area = area
	_arrange()


## Writes only what changed; true when something did.
func show_player(called: String, color: int, points: int, champion: bool) -> bool:
	if [name_line.text, points_line.text, _color, _champion] == [called, str(points), color, champion]:
		return false
	name_line.text = called
	points_line.text = str(points)
	_color = color
	_champion = champion
	_arrange()
	return true


func _arrange() -> void:
	var high := _area.size.y
	if high <= 0.0:
		return
	var pad := roundf(high * PAD)
	var name_px := clampi(Parts.name_px(name_line.text, _area.size.x * NAME_WIDE), ceili(high * NAME_LEAST),
		int(high * NAME_TEXT))
	var points_px := int(high * POINTS_TEXT)
	var side := roundf(high * STAR_SIDE)
	var gap := roundf(high * GAP)
	var name_size := _size_of(name_line, name_px)
	var points_size := _size_of(points_line, points_px)
	var row := side + gap + points_size.x
	var wide := maxf(name_size.x, row) + pad * 2.0
	size = Vector2(wide, name_size.y + points_size.y + pad * 2.0)
	position = _place(wide)
	_put(name_line, Rect2(Vector2(pad, pad), Vector2(wide - pad * 2.0, name_size.y)), name_px)
	var left := roundf((wide - row) / 2.0)
	var second := pad + name_size.y
	star.position = Vector2(left, roundf(second + (points_size.y - side) / 2.0))
	star.size = Vector2(side, side)
	star.queue_redraw()
	_put(points_line, Rect2(Vector2(left + side + gap, second), points_size), points_px)
	add_theme_stylebox_override("panel", Parts.box(Style.CARD, PlayerColors.of(_color),
		maxi(2, roundi(high * EDGE)), high))


func _place(wide: float) -> Vector2:
	var gap := _area.size.x * SIDE
	var right := _area.end.x - gap - wide
	if _champion or right >= _area.position.x + _area.size.x * RIGHT_CLEAR:
		return Vector2(right, _area.position.y + _area.size.y * RIGHT_TOP)
	return Vector2(_area.position.x + gap, _area.position.y + _area.size.y * LEFT_TOP)


static func _size_of(line: Label, px: int) -> Vector2:
	var font := line.get_theme_font("font")
	var wide := font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return Vector2(ceilf(wide), ceilf(font.get_height(px)))


static func _put(line: Label, rect: Rect2, px: int) -> void:
	line.add_theme_font_size_override("font_size", px)
	line.position = rect.position
	line.size = rect.size
