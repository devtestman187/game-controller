## One board's screen, fixed for the whole round: the puzzle's picture at the biggest scale the whole safe area allows
## with its shelf of pieces (shape_shelf.gd) at its right, and the controls lying over them, see-through. On phones,
## tablets and a TV with one board; the big screen's party boards are shape_big_layout.gd's.
##
## The frames (shape_frames.gd) are in field units; the layout says where they lie on the view. The field holds the
## board, the shelf and the rest of the safe area around them; the toy and every piece stay in it.
extends "res://scripts/shape/shape_frames.gd"

const Layout := preload("res://scripts/shape/shape_layout.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Same := preload("res://scripts/shape/shape_fit.gd")

## Shares of the control unit. At 640 x 356 a phone's Turns are 48.8 px (over the 48 a child's finger needs) and Grab
## is 72; a tablet's unit is bigger in the hand, so its Grab is a smaller share.
const MARGIN := 0.013
const TURN := 0.165
const TABLET_TURN := 0.175
const TURN_GAP := 0.013
const GRAB := 0.245
const TABLET_GRAB := 0.21
## The clock under Pause is wide enough for "10:00".
const CLOCK_WIDTH := 0.27
## The end card stands at the shelf. It is this wide where the screen is free right of the board, at least the least to
## hold its words, and never narrower than the shelf.
const CARD_WIDTH := 0.4
const CARD_LEAST_WIDTH := 0.25
## Board units around the picture: its outline lines reach 0.35 past it.
const PICTURE_MARGIN := 1.0

var layout: Layout
var _phone := true
## The px per field unit at the round's deal.
var _zoom := 0.0


## "phone" is for the caller to know: a TV and a narrow phone have the same shape, and the view is in screen pixels.
static func of(puzzle: Puzzle, view: Vector2, safe: Rect2, phone: bool, stick_size: float = 1.0) -> Same:
	var out := Same.new()
	out._phone = phone
	out.layout = _controls(view, safe, phone, stick_size)
	var unit := unit_of(view)
	var room := _room(view, safe)
	var picture := picture_of(puzzle).grow(PICTURE_MARGIN)
	var sized := Shelf.of(puzzle, picture.size, room.size, unit, view.y)
	var scale := sized.puzzle_scale
	var gap := Shelf.BETWEEN_SHARE * unit
	# A group that reaches past Grab has its shelf from the top, so that the buttons cover as few cells as they can.
	var far := picture.size.x * scale + gap + sized.rect.size.x > out._right_of_shelf(unit) - room.position.x
	var shelf_high := (room.size.y if far else sized.rect.size.y) / scale
	sized.move_to(Vector2(picture.end.x + gap / scale, picture.get_center().y - shelf_high / 2.0) * scale)
	out.board_frame = picture
	out.shelf = sized.in_field(Vector2.ZERO, scale)
	out.tray_frame = out.shelf.rect
	out.start = Vector2(picture.position.x + START_INSET, picture.get_center().y)
	out._zoom = scale
	out.lines_for(view.y, scale)
	out._place(view, safe, scale)
	out.field = Rect2((safe.position - out.layout.origin) / scale, safe.size / scale).merge(picture).merge(
		out.shelf.rect)
	return out


## Places the same frames on a view that changed in mid-round: the pieces lie in them, so only the zoom and the
## controls move. A bigger view does not zoom further until the next round.
func relay(view: Vector2, safe: Rect2) -> void:
	layout = _controls(view, safe, _phone, layout.stick_size)
	var room := _room(view, safe)
	var span := _span()
	_place(view, safe, minf(_zoom, minf(room.size.x / span.size.x, room.size.y / span.size.y)))


## The box around every target outline, in field units.
static func picture_of(puzzle: Puzzle) -> Rect2:
	var out := Rect2()
	for i in puzzle.pieces.size():
		var piece := puzzle.pieces[i]
		var box := piece.outline.bounds(piece.target_angle_deg)
		box.position += Constants.BOARD.position + piece.target
		out = box if i == 0 else out.merge(box)
	return out


## The control unit of a view (shape_layout.gd).
static func unit_of(view: Vector2) -> float:
	return minf(view.y, view.x * Layout.UNIT_HEIGHT_PER_WIDTH)


## The safe area, a margin clear of the view's own edges at the sides and of the safe edges above and below.
static func _room(view: Vector2, safe: Rect2) -> Rect2:
	var margin := MARGIN * unit_of(view)
	var left := maxf(safe.position.x, margin)
	var right := minf(safe.end.x, view.x - margin)
	return Rect2(left, safe.position.y + margin, right - left, safe.size.y - 2.0 * margin)


## Board and shelf, with as much above the puzzle's middle as below it: the puzzle stands level with the screen's
## middle, and a shelf that starts at the top stays there.
func _span() -> Rect2:
	var both := board_frame.merge(shelf.rect)
	var middle := board_frame.get_center().y
	var half := maxf(middle - both.position.y, both.end.y - middle)
	return Rect2(both.position.x, middle - half, both.size.x, 2.0 * half)


## The furthest right the shelf may reach with Grab clear of it.
func _right_of_shelf(unit: float) -> float:
	return layout.grab.position.x - Shelf.BETWEEN_SHARE * unit


## Grab in the lower right corner with the two Turns above it, Pause at the top left with the clock under it, and the
## stick in the lower left. Nothing here takes room from the picture.
static func _controls(view: Vector2, safe: Rect2, phone: bool, stick_size: float) -> Layout:
	var out := Layout.new()
	out.stick_size = stick_size
	var unit := unit_of(view)
	var margin := MARGIN * unit
	out.back = Layout.back_rect(safe, unit)
	# Under Pause, at the height it has beside a whole board, so that its numbers stay as large.
	out.clock = Rect2(Vector2.ZERO, Vector2(CLOCK_WIDTH, Layout.CLOCK_HEIGHT) * unit)
	out.clock_under_back(margin)
	var corner := safe.end - Vector2.ONE * margin
	var grab_px := (GRAB if phone else TABLET_GRAB) * unit
	out.grab = Rect2(corner - Vector2.ONE * grab_px, Vector2.ONE * grab_px)
	var turn := Vector2.ONE * (TURN if phone else TABLET_TURN) * unit
	var row := out.grab.position.y - Layout.GRAB_GAP * unit - turn.y
	out.turn_cw = Rect2(Vector2(corner.x - turn.x, row), turn)
	out.turn_ccw = Rect2(Vector2(out.turn_cw.position.x - TURN_GAP * unit - turn.x, row), turn)
	out.place_rest(safe, margin, safe.position.x + margin + grab_px / 2.0)
	out.stick = Rect2(safe.position,
		Vector2(maxf(grab_px, 2.0 * out.stick_radius()) + 2.0 * margin, safe.size.y))
	out.place_landing(view, unit)
	return out


## Puts board and shelf on the view at this scale. With room to spare the shelf stays left of Grab and the puzzle, as
## far as that lets it, right of the stick; a wider group takes the whole safe width.
func _place(view: Vector2, safe: Rect2, scale: float) -> void:
	var unit := unit_of(view)
	var room := _room(view, safe)
	var span := _span()
	var size := span.size * scale
	var right := _right_of_shelf(unit)
	var x := room.end.x - size.x
	if size.x <= right - room.position.x:
		var clear_of_stick := layout.stick_rest.x + layout.stick_radius() + Shelf.BETWEEN_SHARE * unit
		x = maxf(room.position.x + (right - room.position.x - size.x) / 2.0, minf(right - size.x, clear_of_stick))
	layout.px_per_unit = scale
	layout.origin = Vector2(x, room.position.y + (room.size.y - size.y) / 2.0) - span.position * scale
	layout.board = Rect2(layout.at_field(board_frame.position), board_frame.size * scale)
	var cells := Rect2(layout.at_field(shelf.rect.position), shelf.rect.size * scale)
	var edge := safe.end.x - MARGIN * unit
	var free := edge - layout.board.end.x - MARGIN * unit
	var card := clampf(free, maxf(cells.size.x, CARD_LEAST_WIDTH * unit), maxf(cells.size.x, CARD_WIDTH * unit))
	# The end card's place: shape_layout calls it the tray.
	layout.tray = Rect2(minf(cells.position.x, edge - card), room.position.y, card, room.size.y)
