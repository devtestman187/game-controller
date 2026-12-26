## The part of the field one round is drawn and played in, in field units. These are the values of the whole board and
## tray (the big screen's boards); shape_fit.gd narrows them to one puzzle with its shelf. Fixed for a round.
extends RefCounted

const Constants := preload("res://scripts/shape/shape_constants.gd")
const Shelf := preload("res://scripts/shape/shape_shelf.gd")
## The pointer's start, from the board frame's left on a zoomed phone (today's app: _dotInset).
const START_INSET := 6.0
const LINE_SHARE_OF_VIEW := 4.02 / 440.0

## The part of the board that is drawn, where a piece dropped off target is wrong.
var board_frame := Constants.BOARD
## Where the pieces are dealt.
var tray_frame := Constants.TRAY
## Where the pointer and every piece stay.
var field := Rect2(0, Constants.FIELD_TOP, Constants.FIELD_SIZE.x, Constants.FIELD_SIZE.y - Constants.FIELD_TOP)
var start := Vector2(Constants.START_X, Constants.BOARD.get_center().y)
## The shelf the pieces start on, its cells in field units; null where they are dealt in the tray.
var shelf: Shelf = null
## The target lines' width in field units.
var line_width := 0.7


## The lines the same width on the screen for every puzzle: the tower's on a 440 px high phone, 4 px, and the same
## share of any other view's height.
func lines_for(view_height: float, px_per_unit: float) -> void:
	line_width = LINE_SHARE_OF_VIEW * view_height / px_per_unit
