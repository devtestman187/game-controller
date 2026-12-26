## The puzzle checker's tray rule (rules/checker.gd): the biggest scale at which a narrow phone would show the puzzle's
## picture and, right beside it, a tray holding every deal. The game's one-board screens have a shelf instead
## (shape_fit.gd); the rule stays so that a new puzzle has pieces of the sizes the first 18 have.
extends "res://scripts/shape/shape_frames.gd"

const Layout := preload("res://scripts/shape/shape_layout.gd")
const Fit := preload("res://scripts/shape/shape_fit.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Deal := preload("res://scripts/shape/shape_deal.gd")
const Tray := preload("res://scripts/shape/rules/rules_tray.gd")
const Start := preload("res://scripts/shape/shape_start.gd")
const Try := preload("res://scripts/shape/shape_try.gd")
const Same := preload("res://scripts/shape/shape_tray_fit.gd")

## Shares of the control unit taken by the controls' columns beside the frames.
const MARGIN := 0.013
const STICK_WIDTH := 0.2
const TURN := 0.165
const TURN_GAP := 0.013
## Halvings of the range of scales: ends within 0.01 px per unit of the best.
const SEARCH_STEPS := 10
## The draws a deal may take for a tray to count as big enough, well under the game's DEAL_ATTEMPTS: a round's own
## seed is not one of the checked starts, and it must find room too.
const FIT_ATTEMPTS := 10
## One search a puzzle, view and safe area: it takes many deals.
static var _scales: Dictionary[String, float] = {}

## The view's px per field unit: the searched one, or shape_layout's where no scale holds every deal.
var px_per_unit := 0.0
var _zoomed := false


static func of(puzzle: Puzzle, view: Vector2, safe: Rect2) -> Same:
	var out := Same.new()
	var layout := Layout.of(view, safe)
	out.px_per_unit = layout.px_per_unit
	var room := _room(view, safe)
	var picture := Fit.picture_of(puzzle).grow(Fit.PICTURE_MARGIN)
	var scale := _known_scale(puzzle, room.size, picture, layout.px_per_unit)
	if scale == 0.0:
		return out
	out.board_frame = picture
	out.tray_frame = _tray_at(scale, room.size, picture)
	out.field = picture.merge(out.tray_frame)
	out.start = Vector2(picture.position.x + START_INSET, picture.get_center().y)
	out.px_per_unit = scale
	out._zoomed = true
	return out


## False where no scale holds every deal.
func is_zoomed() -> bool:
	return _zoomed


## Where the frames may lie: between the stick's column and the right column.
static func _room(view: Vector2, safe: Rect2) -> Rect2:
	var unit := minf(view.y, view.x * Layout.UNIT_HEIGHT_PER_WIDTH)
	var margin := MARGIN * unit
	var right := (2.0 * TURN + TURN_GAP) * unit
	return Rect2(safe.position + Vector2(STICK_WIDTH * unit + 2.0 * margin, margin),
		safe.size - Vector2(STICK_WIDTH * unit + right + 4.0 * margin, 2.0 * margin))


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
