## The big screen's Shape Race at one scale: two boards side by side, or one, each cropped to its picture with its tray,
## the words above each board and one clock. Both boards have the same frames in field units and their own place on
## the screen. shape_big_fit.gd finds the scale.
extends RefCounted

const Frames := preload("res://scripts/shape/shape_frames.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")

## Shares of the view's height: the edge left free; the row of the words, which hold "3/9" and three heads; their
## width; the clock's width.
const MARGIN_SHARE := 0.005
const WORDS_HEIGHT_SHARE := 0.065
const WORDS_WIDTH_SHARE := 0.42
const CLOCK_WIDTH_SHARE := 0.2
## A character stands beside the piece it carries: 11 % of the board wide and 16 % high with its hat, in field units.
## Its width lies at each screen edge, and above a field half its height, as it stands beside a piece that stays in the
## field; so it is never cut off.
const CHARACTER := Vector2(0.11 * Constants.BOARD.size.x, 0.16 * Constants.BOARD.size.y)
## Between tray pieces, and between them and the tray's sides; tighter than playing alone, where a thumb aims at one.
const TRAY_GAP := 1.0

## The same for every board: board, tray and the room the hand and pieces stay in, in field units.
var frames := Frames.new()
## Screen px per field unit; 0 until place() fits.
var px_per_unit := 0.0
var tray_below := true
## By board, from the left: the screen point of the field's (0, 0), the board, the tray and the words' room.
var origins: Array[Vector2] = []
var boards: Array[Rect2] = []
var trays: Array[Rect2] = []
var words: Array[Rect2] = []
var clock := Rect2()
## Where the round's pieces lie in a tray, in field units, in the puzzle's order; the search fills it.
var lies: Array[Lie] = []
var _view: Vector2
var _safe: Rect2
## The box around the target outlines with their margin, in field units.
var _picture: Rect2
var _sides: int


func _init(view: Vector2, safe: Rect2, picture: Rect2, sides: int) -> void:
	_view = view
	_safe = safe
	_picture = picture
	_sides = sides


## Lays everything out at this scale, with each tray below its board or beside it. False when there is no room for the
## picture, the characters and a tray at all; whether every deal fits the tray is the search's to ask.
func place(scale: float, below: bool) -> bool:
	if scale <= 0.0:
		return false
	var margin := MARGIN_SHARE * _view.y
	var top := margin + maxf(WORDS_HEIGHT_SHARE * _view.y, CHARACTER.y / 2.0 * scale)
	var half := _safe.size.x / _sides
	# A character at each screen edge; two boards share the room for one between them.
	var characters := 2.0 if _sides == 1 else 1.5
	var room := Vector2(half / scale - characters * CHARACTER.x, (_safe.size.y - top - margin) / scale)
	var spare := room - _picture.size
	# A tray no wider than its own gaps holds nothing.
	if spare.x < 0.0 or spare.y < 0.0 or (spare.y if below else spare.x) <= 2.0 * TRAY_GAP:
		return false
	px_per_unit = scale
	tray_below = below
	_set_frames(room)
	frames.lines_for(_view.y, scale)
	_set_places(half, top)
	_set_words(margin)
	return true


func at_field(side: int, point: Vector2) -> Vector2:
	return origins[side] + point * px_per_unit


## Below, the tray takes the whole width and what the picture leaves of the height. Beside, it takes the whole height,
## level with the picture's middle, and what the picture leaves of the width.
func _set_frames(room: Vector2) -> void:
	frames.board_frame = _picture
	if tray_below:
		frames.tray_frame = Rect2(_picture.get_center().x - room.x / 2.0, _picture.end.y, room.x, room.y - _picture.size.y)
	else:
		var y := clampf(_picture.get_center().y - room.y / 2.0, _picture.end.y - room.y, _picture.position.y)
		frames.tray_frame = Rect2(_picture.end.x, y, room.x - _picture.size.x, room.y)
	frames.field = _picture.merge(frames.tray_frame)
	frames.start = Vector2(_picture.position.x + Frames.START_INSET, _picture.get_center().y)


## Each field under the words. A field takes all its half's room, so it starts one character from the screen's edge,
## or, right of another board, half a character from the middle.
func _set_places(half: float, top: float) -> void:
	origins.clear()
	boards.clear()
	trays.clear()
	for side in _sides:
		var inset := CHARACTER.x if side == 0 else CHARACTER.x / 2.0
		var left := _safe.position.x + side * half + inset * px_per_unit
		origins.append(Vector2(left, _safe.position.y + top) - frames.field.position * px_per_unit)
		boards.append(Rect2(at_field(side, frames.board_frame.position), frames.board_frame.size * px_per_unit))
		trays.append(Rect2(at_field(side, frames.tray_frame.position), frames.tray_frame.size * px_per_unit))


## The words over their board's middle. The clock between two boards; with one board it is right of the words, over a
## tray that stands beside.
func _set_words(margin: float) -> void:
	words.clear()
	var y := _safe.position.y + margin
	var high := WORDS_HEIGHT_SHARE * _view.y
	var wide := WORDS_WIDTH_SHARE * _view.y
	for board in boards:
		var x := clampf(board.get_center().x - wide / 2.0, _safe.position.x, _safe.end.x - wide)
		words.append(Rect2(x, y, wide, high))
	var clock_wide := CLOCK_WIDTH_SHARE * _view.y
	var clock_x := _safe.get_center().x - clock_wide / 2.0
	if _sides == 1:
		var wanted := trays[0].get_center().x - clock_wide / 2.0
		clock_x = minf(maxf(wanted, words[0].end.x + margin), _safe.end.x - clock_wide - margin)
	clock = Rect2(clock_x, y, clock_wide, high)
