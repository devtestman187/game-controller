## A party's Shape Race on a large screen is read from a sofa: what carries words grows with the screen's height, as
## the other party pages' buttons do. The control unit alone leaves them a phone's size there.
extends RefCounted

const Layout := preload("res://scripts/shape/shape_layout.gd")
const Clock := preload("res://scripts/shape/shape_clock.gd")
const Style := preload("res://scripts/style.gd")

## Screens at least this high in px count as large, unless they are phones, whose own pixels pass it too.
const LARGE_FROM_PX := 700.0
## The clear space left between Back and the board under it.
const BOARD_GAP_PX := 4.0


## The least text in px on this screen, the corner buttons' share of the safe height; 0 where nothing grows.
static func least_px(view: Vector2, safe: Rect2, phone: bool) -> int:
	if phone or view.y < LARGE_FROM_PX:
		return 0
	return ceili(safe.size.y * Style.CORNER_TEXT)


## Grows Back and the clock for text of this size. Both keep their top, Back its left side and the clock its middle.
## "back_share" is Back's text as a share of its height; where the board leaves less height than that, only the
## width grows and the text stands higher in the button.
static func grow(layout: Layout, text_px: int, back_share: float) -> void:
	var back_high := ceilf(text_px / back_share)
	if back_high > layout.back.size.y:
		var room := layout.board.position.y - layout.back.position.y - BOARD_GAP_PX
		layout.back.size = Vector2(layout.back.size.x * back_high / layout.back.size.y,
			clampf(back_high, layout.back.size.y, maxf(room, layout.back.size.y)))
	var clock_high := ceilf(text_px / Clock.FONT_SHARE)
	if clock_high > layout.clock.size.y:
		var bigger := layout.clock.size * (clock_high / layout.clock.size.y)
		layout.clock = Rect2(Vector2(layout.clock.get_center().x - bigger.x / 2.0, layout.clock.position.y), bigger)
