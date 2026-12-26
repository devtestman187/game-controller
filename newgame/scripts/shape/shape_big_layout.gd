## The big screen's Shape Race: two boards side by side, or one, each cropped to its picture with its shelf of pieces
## (shape_shelf.gd), the words above each board and one clock. Both boards have the same frames in field units and their
## own place on the screen. Each board's shelf lies under it in rows; one board's may stand at its right, as on a phone,
## when that draws the puzzle bigger.
extends RefCounted

const Frames := preload("res://scripts/shape/shape_frames.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Shelf := preload("res://scripts/shape/shape_shelf.gd")
const Fit := preload("res://scripts/shape/shape_fit.gd")
const Same := preload("res://scripts/shape/shape_big_layout.gd")

## Shares of the view's height: the edge left free; the row of the words, which hold "3/9" and three heads; their
## width; the clock's width.
const MARGIN_SHARE := 0.005
const WORDS_HEIGHT_SHARE := 0.065
const WORDS_WIDTH_SHARE := 0.42
const CLOCK_WIDTH_SHARE := 0.2
## The least a cell is on a TV (and a tablet as host): 90 px of 1080, so that a small piece is seen from the couch; ten
## pieces take two rows then. A phone as host is held nearer, so its least is the phone's own (Shelf.LEAST_SHARE, 48 of
## 360).
const TV_LEAST_SHARE := 90.0 / 1080.0
## Where the width has room, a TV's cells give the puzzle no more than down to this: a toy stands about twice as high as
## the least cell and would bury a shelf of them. A phone's least is already this large for its screen.
const TV_EASY_SHARE := 100.0 / 1080.0
## A character stands beside the piece it carries: 11 % of the board wide and 16 % high with its hat, in field units.
## Its width lies at each screen edge, and above a field half its height, as it stands beside a piece that stays in the
## field; so it is never cut off.
const CHARACTER := Vector2(0.11 * Constants.BOARD.size.x, 0.16 * Constants.BOARD.size.y)
## Halvings of the range of scales for a shelf in rows, whose cells shrink as the characters grow.
const HALVINGS := 30
## Scales closer than this are one, and then the larger cells are taken.
const SAME_SCALE := 0.001


## One way to stand a shelf by its board: the shelf in view px at (0, 0), and the px a field unit it leaves.
class Place:
	var shelf: Shelf
	var below := true
	var scale := 0.0

	func beats(other: Place) -> bool:
		if other == null or scale > other.scale + SAME_SCALE:
			return true
		return scale > other.scale - SAME_SCALE and shelf.cell > other.shelf.cell


## The same for every board: board, shelf and the room the hand and pieces stay in, in field units.
var frames := Frames.new()
## Screen px per field unit.
var px_per_unit := 0.0
var shelf_below := true
## By board, from the left: the screen point of the field's (0, 0), the board, the shelf and the words' room.
var origins: Array[Vector2] = []
var boards: Array[Rect2] = []
var shelves: Array[Rect2] = []
var words: Array[Rect2] = []
var clock := Rect2()
var _view: Vector2
var _safe: Rect2
## The box around the target outlines with their margin, in field units.
var _picture: Rect2
var _sides: int
## The least a cell is, in view px.
var _least := 0.0
## The size cells are not made smaller than for the puzzle's sake, where the width has room for it; in view px.
var _easy := 0.0


func _init(view: Vector2, safe: Rect2, picture: Rect2, sides: int) -> void:
	_view = view
	_safe = safe
	_picture = picture
	_sides = sides


## The layout for this puzzle on this screen. "phone" is for the caller to know, as for Shape Race on one screen.
static func of(puzzle: Puzzle, view: Vector2, safe: Rect2, sides: int, phone: bool) -> Same:
	# A safe part under half the view (a window far smaller than its screen) says nothing: the whole view is used.
	var trusted := safe.size.x >= view.x / 2.0 and safe.size.y >= view.y / 2.0
	var room := safe if trusted else Rect2(Vector2.ZERO, view)
	var out := Same.new(view, room, Fit.picture_of(puzzle).grow(Fit.PICTURE_MARGIN), sides)
	var most := Shelf.CELL_SHARE * out._unit()
	out._least = minf((Shelf.LEAST_SHARE if phone else TV_LEAST_SHARE) * view.y, most)
	out._easy = out._least if phone else minf(TV_EASY_SHARE * view.y, most)
	var best: Place = null
	# One row or two; more only when two cannot hold the least cell.
	for rows in range(1, puzzle.pieces.size() + 1):
		if rows > 2 and best != null:
			break
		var one := out._below(puzzle, rows)
		if one != null and one.beats(best):
			best = one
	if sides == 1:
		var other := out._beside(puzzle)
		if other.beats(best):
			best = other
	out._lay(best)
	return out


func at_field(side: int, point: Vector2) -> Vector2:
	return origins[side] + point * px_per_unit


func _unit() -> float:
	return Fit.unit_of(_view)


func _half() -> float:
	return _safe.size.x / _sides


## A character at each screen edge; two boards share the room for one between them. In field units.
func _inset() -> float:
	return (2.0 if _sides == 1 else 1.5) * CHARACTER.x


## The height between the margins.
func _high() -> float:
	return _safe.size.y - 2.0 * MARGIN_SHARE * _view.y


## The most px a unit the height allows for a picture with "extra" px under it: below the words, and with half a
## character above the field.
func _height_scale(extra: float) -> float:
	return minf((_high() - WORDS_HEIGHT_SHARE * _view.y - extra) / _picture.size.y,
		(_high() - extra) / (_picture.size.y + CHARACTER.y / 2.0))


## The shelf in this many rows under the board, or null when its cells would be under the least. The puzzle is drawn as
## large as cells of the easy size, or the narrower ones the width holds, leave it; then the cells grow into what is
## left.
func _below(puzzle: Puzzle, rows: int) -> Place:
	var out := Place.new()
	var low := 0.0
	var high := _half() / (_picture.size.x + _inset())
	for step in HALVINGS + 1:
		# The widest scale first, which most screens take.
		var scale := high if step == 0 else (low + high) / 2.0
		var small := _rows(puzzle.pieces.size(), rows, Vector2(_half() - _inset() * scale, _easy), _unit())
		if small.cell >= _least - SAME_SCALE and \
				scale <= _height_scale(Shelf.BETWEEN_SHARE * _unit() + small.rect.size.y):
			low = scale
			out.scale = scale
			if step == 0:
				break
		else:
			high = scale
	if out.scale == 0.0:
		return null
	var room := Vector2(_half() - _inset() * out.scale, _most_cell(puzzle.pieces.size(), rows, out.scale))
	out.shelf = _rows(puzzle.pieces.size(), rows, room, _unit())
	out.shelf.pieces = Shelf.order(puzzle)
	return out


## The largest cell the height leaves under a picture at this scale, up to the phone's most.
func _most_cell(count: int, rows: int, scale: float) -> float:
	var unit := _unit()
	var high := minf(_high() - WORDS_HEIGHT_SHARE * _view.y - scale * _picture.size.y,
		_high() - scale * (_picture.size.y + CHARACTER.y / 2.0)) - Shelf.BETWEEN_SHARE * unit
	var down := ceili(count / float(ceili(count / float(rows))))
	var cell := (high - 2.0 * Shelf.PAD_SHARE * unit - (down - 1) * Shelf.GAP_SHARE * unit) / down
	return clampf(cell, _least, Shelf.CELL_SHARE * unit)


## Cells in rows, filled row by row, as large as the room's width allows and no larger than its y.
static func _rows(count: int, rows: int, room: Vector2, unit: float) -> Shelf:
	var across := ceili(count / float(rows))
	var pad := Shelf.PAD_SHARE * unit
	var gap := Shelf.GAP_SHARE * unit
	var out := Shelf.new()
	out.columns = across
	out.cell = minf(room.y, (room.x - 2.0 * pad - (across - 1) * gap) / across)
	var step := out.cell + gap
	out.rect.size = Vector2(across, ceili(count / float(across))) * step - Vector2.ONE * gap + Vector2.ONE * 2.0 * pad
	for i in count:
		var at := Vector2.ONE * pad + Vector2(i % across, floori(i / float(across))) * step
		out.cells.append(Rect2(at, Vector2.ONE * out.cell))
	return out


## The phone's shelf at the right of one board.
func _beside(puzzle: Puzzle) -> Place:
	var wide := _half() / (_picture.size.x + _inset())
	var head := maxf(WORDS_HEIGHT_SHARE * _view.y, CHARACTER.y / 2.0 * minf(wide, _high() / _picture.size.y))
	var room := Vector2(_half() - _inset() * minf(wide, _high() / _picture.size.y), _high() - head)
	var out := Place.new()
	out.below = false
	out.shelf = Shelf.of(puzzle, _picture.size, room, _unit(), _view.y)
	var side := (_half() - Shelf.BETWEEN_SHARE * _unit() - out.shelf.rect.size.x) / (_picture.size.x + _inset())
	out.scale = minf(minf(side, _height_scale(0.0)), (_high() - out.shelf.rect.size.y) / (CHARACTER.y / 2.0))
	return out


## Lays the frames and every board's place on the screen.
func _lay(place: Place) -> void:
	px_per_unit = place.scale
	shelf_below = place.below
	var gap := Shelf.BETWEEN_SHARE * _unit() / px_per_unit
	var size := place.shelf.rect.size / px_per_unit
	var middle := _picture.get_center()
	var at := Vector2(middle.x - size.x / 2.0, _picture.end.y + gap) if shelf_below \
		else Vector2(_picture.end.x + gap, middle.y - size.y / 2.0)
	place.shelf.move_to(at * px_per_unit)
	frames.board_frame = _picture
	frames.shelf = place.shelf.in_field(Vector2.ZERO, px_per_unit)
	frames.tray_frame = frames.shelf.rect
	frames.field = _picture.merge(frames.shelf.rect)
	frames.start = Vector2(_picture.position.x + Frames.START_INSET, middle.y)
	frames.lines_for(_view.y, px_per_unit)
	_set_places()
	_set_words(MARGIN_SHARE * _view.y)


## Each field in the middle of what its half leaves beside the characters, and of what the words leave of the height.
func _set_places() -> void:
	var margin := MARGIN_SHARE * _view.y
	var least_top := margin + maxf(WORDS_HEIGHT_SHARE * _view.y, CHARACTER.y / 2.0 * px_per_unit)
	var field := frames.field.size * px_per_unit
	var top := least_top + maxf(_safe.size.y - margin - least_top - field.y, 0.0) / 2.0
	var free := _half() - _inset() * px_per_unit - field.x
	for side in _sides:
		var inset := CHARACTER.x if side == 0 else CHARACTER.x / 2.0
		var left := _safe.position.x + side * _half() + inset * px_per_unit + free / 2.0
		origins.append(Vector2(left, _safe.position.y + top) - frames.field.position * px_per_unit)
		boards.append(Rect2(at_field(side, frames.board_frame.position), frames.board_frame.size * px_per_unit))
		shelves.append(Rect2(at_field(side, frames.shelf.rect.position), frames.shelf.rect.size * px_per_unit))


## The words over their board's middle. The clock between two boards; with one board it is right of the words, over a
## shelf that stands beside.
func _set_words(margin: float) -> void:
	var y := _safe.position.y + margin
	var high := WORDS_HEIGHT_SHARE * _view.y
	var wide := WORDS_WIDTH_SHARE * _view.y
	for board in boards:
		var x := clampf(board.get_center().x - wide / 2.0, _safe.position.x, _safe.end.x - wide)
		words.append(Rect2(x, y, wide, high))
	var clock_wide := CLOCK_WIDTH_SHARE * _view.y
	var clock_x := _safe.get_center().x - clock_wide / 2.0
	if _sides == 1:
		var wanted := shelves[0].get_center().x - clock_wide / 2.0
		clock_x = minf(maxf(wanted, words[0].end.x + margin), _safe.end.x - clock_wide - margin)
	clock = Rect2(clock_x, y, clock_wide, high)
