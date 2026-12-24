## What every party page shares: the paper, where the main and corner buttons go and how big their text is. Sizes are
## shares of the safe area, so they hold the readability floors on a phone and a TV alike.
extends RefCounted

const Style := preload("res://scripts/style.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")

## The one main button of a page is bottom center on every page, so a child always finds it in the same place.
const MAIN_WIDE := 0.42
const MAIN_HIGH := 0.2
const MAIN_BOTTOM := 0.05
const MAIN_TEXT := 0.08
## The small button in the top right corner; its gaps to the edges keep it off the page's title.
const CORNER_WIDE := 0.2
const CORNER_HIGH := 0.11
const CORNER_TOP := 0.03
const CORNER_SIDE := 0.02
const CORNER_TEXT := 0.045
## The row of players: its top and side margins, and its gap to the main button.
const PLAYERS_TOP := 0.28
const PLAYERS_SIDE := 0.02
const PLAYERS_ABOVE_MAIN := 0.03
## Text in the row: a name (smaller where ten wide letters would not fit), the points and this game's gain.
const NAME_TEXT := 0.055
const POINTS_TEXT := 0.09
const GAIN_TEXT := 0.065


static func paper() -> ColorRect:
	var back := ColorRect.new()
	back.name = "Paper"
	back.color = Style.PAPER
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return back


static func button(node_name: String, words: String) -> Button:
	var b := Style.button(words)
	b.name = node_name
	return b


## Puts a button on its rectangle; text_share is the text's size as a share of the safe height.
static func place(b: Button, rect: Rect2, text_share: float, area: Rect2) -> void:
	b.add_theme_font_size_override("font_size", int(area.size.y * text_share))
	b.position = rect.position
	b.size = rect.size


static func main_rect(area: Rect2) -> Rect2:
	var size := Vector2(area.size.x * MAIN_WIDE, _finger(area.size.y * MAIN_HIGH))
	var top := area.end.y - area.size.y * MAIN_BOTTOM - size.y
	return Rect2(Vector2(area.get_center().x - size.x / 2.0, top), size)


static func corner_rect(area: Rect2) -> Rect2:
	var size := Vector2(area.size.x * CORNER_WIDE, _finger(area.size.y * CORNER_HIGH))
	var left := area.end.x - area.size.x * CORNER_SIDE - size.x
	return Rect2(Vector2(left, area.position.y + area.size.y * CORNER_TOP), size)


## The corner button's place mirrored to the left, for a page that has two.
static func left_corner_rect(area: Rect2) -> Rect2:
	var right := corner_rect(area)
	return Rect2(Vector2(area.position.x + area.size.x * CORNER_SIDE, right.position.y), right.size)


## Where the row of players stands: under the corner button, down to just above the main button.
static func players_rect(area: Rect2) -> Rect2:
	var side := area.size.x * PLAYERS_SIDE
	var top := area.position.y + area.size.y * PLAYERS_TOP
	var bottom := main_rect(area).position.y - area.size.y * PLAYERS_ABOVE_MAIN
	return Rect2(area.position.x + side, top, area.size.x - side * 2.0, bottom - top)


## A height no lower than a finger can hit.
static func _finger(high: float) -> float:
	return maxf(high, SpeedLog.MIN_TOUCH_PX)
