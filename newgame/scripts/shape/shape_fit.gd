## The zoom of one puzzle on one view, fixed for the whole round. A phone shows only the picture and, right beside it,
## a tray just big enough for every deal, between narrower controls; so each puzzle gets the biggest scale it can.
## Tablets and TVs keep shape_layout's picture of the whole board and tray.
##
## The frames (shape_frames.gd) are in field units; the layout says where they lie on the view. On a zoomed phone the
## pointer and every piece stay inside the two frames together, as today's app keeps them in its cropped world.
extends "res://scripts/shape/shape_frames.gd"

const Layout := preload("res://scripts/shape/shape_layout.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Deal := preload("res://scripts/shape/shape_deal.gd")
const Tray := preload("res://scripts/shape/rules/rules_tray.gd")
const Start := preload("res://scripts/shape/shape_start.gd")
const Try := preload("res://scripts/shape/shape_try.gd")
const Same := preload("res://scripts/shape/shape_fit.gd")

## Shares of the control unit, narrower than shape_layout's columns so that the frames get the width. At 640 x 356:
## stick column 59 px, Turns 48.8 (over the 48 a child's finger needs), Grab 72, whose stick ring just fits the
## stick column.
const MARGIN := 0.013
const STICK_WIDTH := 0.2
const TURN := 0.165
const TURN_GAP := 0.013
const GRAB := 0.245
## Board units around the picture: its outline lines reach 0.35 past it.
const PICTURE_MARGIN := 1.0
## Halvings of the range of scales: ends within 0.01 px per unit of the best.
const SEARCH_STEPS := 10
## The draws a deal may take for a tray to count as big enough, well under the game's DEAL_ATTEMPTS: a round's own
## seed is not one of the checked starts, and it must find room too.
const FIT_ATTEMPTS := 10
## One search a puzzle, view and safe area: it takes many deals.
static var _scales: Dictionary[String, float] = {}

var layout: Layout
## The zoom's px per unit, or 0 when this view is not zoomed.
var _zoom := 0.0


## "phone" is for the caller to know: a TV and a narrow phone have the same shape, and the view is in screen pixels.
static func of(puzzle: Puzzle, view: Vector2, safe: Rect2, phone: bool, stick_size: float = 1.0) -> Same:
	var out := Same.new()
	out.layout = Layout.of(view, safe, stick_size)
	if not phone:
		return out
	var room := _room(view, safe, stick_size)
	var picture := _picture(puzzle).grow(PICTURE_MARGIN)
	var scale := _known_scale(puzzle, room.size, picture, out.layout.px_per_unit)
	# No scale above shape_layout's own holds every deal: its whole board and tray stay.
	if scale == 0.0:
		return out
	out.board_frame = picture
	out.tray_frame = _tray_at(scale, room.size, picture)
	out.field = picture.merge(out.tray_frame)
	out.start = Vector2(picture.position.x + START_INSET, picture.get_center().y)
	out._zoom = scale
	out._place_frames(room, scale)
	out._place_controls(view, safe)
	return out


## False on tablets and TVs, and on a phone where no scale holds every deal.
func is_zoomed() -> bool:
	return _zoom > 0.0


## Places the same frames on a view that changed in mid-round: the pieces lie in them, so only the zoom and the
## controls move. A bigger view does not zoom further until the next round.
func relay(view: Vector2, safe: Rect2) -> void:
	var stick_size := layout.stick_size
	layout = Layout.of(view, safe, stick_size)
	if _zoom == 0.0:
		return
	var room := _room(view, safe, stick_size)
	_place_frames(room, minf(_zoom, minf(room.size.x / field.size.x, room.size.y / field.size.y)))
	_place_controls(view, safe)


static func _unit(view: Vector2) -> float:
	return minf(view.y, view.x * Layout.UNIT_HEIGHT_PER_WIDTH)


## Where the frames may lie: between the stick's column, wider for a big ring, and the right column.
static func _room(view: Vector2, safe: Rect2, stick_size: float) -> Rect2:
	var unit := _unit(view)
	var margin := MARGIN * unit
	var right := (2.0 * TURN + TURN_GAP) * unit
	var ring := 2.0 * Layout.STICK_RADIUS_SHARE * stick_size * GRAB * unit
	var wider := maxf(0.0, ring - STICK_WIDTH * unit)
	return Rect2(safe.position + Vector2(STICK_WIDTH * unit + 2.0 * margin + wider, margin),
		safe.size - Vector2(STICK_WIDTH * unit + right + 4.0 * margin + wider, 2.0 * margin))


## The box around every target outline, in field units.
static func _picture(puzzle: Puzzle) -> Rect2:
	var out := Rect2()
	for i in puzzle.pieces.size():
		var piece := puzzle.pieces[i]
		var box := piece.outline.bounds(piece.target_angle_deg)
		box.position += Constants.BOARD.position + piece.target
		out = box if i == 0 else out.merge(box)
	return out


## _best_scale, searched once for the same pieces in the same room.
static func _known_scale(puzzle: Puzzle, room: Vector2, picture: Rect2, least: float) -> float:
	var key := "%s %s %s %s" % [room, picture, least, puzzle.level]
	for piece in puzzle.pieces:
		key += " %s %s %s %s" % [piece.outline.points, piece.outline.radius, piece.target_angle_deg, piece.rotated]
	if not _scales.has(key):
		_scales[key] = _best_scale(puzzle, room, picture, least)
	return _scales[key]


## The biggest scale whose tray holds every deal, or 0 when not even "least" does.
static func _best_scale(puzzle: Puzzle, room: Vector2, picture: Rect2, least: float) -> float:
	var high := minf(room.x / picture.size.x, room.y / picture.size.y)
	if high < least:
		return 0.0
	# Every tray takes the same starts, so their drawings are kept from one to the next.
	var dealer := Deal.new(puzzle)
	var starts: Array[Start] = []
	for number in Tray.TRAY_START_COUNT:
		var rng := RandomNumberGenerator.new()
		rng.seed = number
		starts.append(Start.new(rng))
	if not _holds(dealer, starts, _tray_at(least, room, picture)):
		return 0.0
	var low := least
	for step in SEARCH_STEPS:
		var middle := (low + high) / 2.0
		if _holds(dealer, starts, _tray_at(middle, room, picture)):
			low = middle
		else:
			high = middle
	return low


## Right of the picture: the width left at this scale, up to the full tray's, and the room's height, up to the
## field's below its top strip; level with the picture's middle as far as the field lets it.
static func _tray_at(scale: float, room: Vector2, picture: Rect2) -> Rect2:
	var size := Vector2(minf(room.x / scale - picture.size.x, Constants.TRAY.size.x),
		minf(room.y / scale, Constants.FIELD_SIZE.y - Constants.FIELD_TOP))
	var top := clampf(picture.get_center().y - size.y / 2.0, Constants.FIELD_TOP, Constants.FIELD_SIZE.y - size.y)
	return Rect2(Vector2(picture.end.x, top), size)


## Whether at every start the pieces, as the game deals them, lie inside this tray, the rows' gap from its sides, and
## clear of each other. A start that fails moves to the front: it is the likeliest to fail the next tray too.
static func _holds(dealer: Deal, starts: Array[Start], tray: Rect2) -> bool:
	var room := tray.grow(Tray.TRAY_SLACK - Constants.TRAY_GAP)
	for n in starts.size():
		var start := starts[n]
		if not _clear(dealer.best(start, tray, FIT_ATTEMPTS), room):
			starts.remove_at(n)
			starts.push_front(start)
			return false
	return true


static func _clear(dealt: Try, room: Rect2) -> bool:
	var boxes: Array[Rect2] = []
	for i in dealt.pieces.size():
		var box := dealt.box_of(i)
		if not room.encloses(box):
			return false
		var inner := box.grow(-Tray.TRAY_SLACK)
		for other in boxes:
			if other.intersects(inner):
				return false
		boxes.append(inner)
	return true


## The two frames, centered in the room at this scale.
func _place_frames(room: Rect2, scale: float) -> void:
	var span := board_frame.merge(tray_frame)
	layout.px_per_unit = scale
	layout.origin = room.position + (room.size - span.size * scale) / 2.0 - span.position * scale
	layout.board = Rect2(layout.at_field(board_frame.position), board_frame.size * scale)
	layout.tray = Rect2(layout.at_field(tray_frame.position), tray_frame.size * scale)


## The stick has all the room left of the frames. The right column has Grab at the bottom, the two Turns above it and
## the clock at the top, so that the frames get the whole height.
func _place_controls(view: Vector2, safe: Rect2) -> void:
	var unit := _unit(view)
	var margin := MARGIN * unit
	var corner := safe.end - Vector2.ONE * margin
	layout.grab = Rect2(corner - Vector2.ONE * GRAB * unit, Vector2.ONE * GRAB * unit)
	var turn := Vector2.ONE * TURN * unit
	var row := layout.grab.position.y - Layout.GRAB_GAP * unit - turn.y
	layout.turn_cw = Rect2(Vector2(corner.x - turn.x, row), turn)
	layout.turn_ccw = Rect2(Vector2(layout.turn_cw.position.x - TURN_GAP * unit - turn.x, row), turn)
	layout.clock = Rect2(layout.turn_ccw.position.x, safe.position.y + margin,
		corner.x - layout.turn_ccw.position.x, Layout.CLOCK_HEIGHT * unit)
	layout.stick = Rect2(safe.position, Vector2(layout.board.position.x - margin - safe.position.x, safe.size.y))
	layout.place_rest(safe, margin, (safe.position.x + layout.board.position.x) / 2.0)
	layout.place_landing(view, unit)
