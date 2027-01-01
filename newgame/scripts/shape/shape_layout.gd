## Where everything of the Shape Race screen goes, from the view and its safe part. The room for the controls at
## their normal size is reserved first; the board and tray get all the rest. The controls go beside the field (wide
## phones) or in a band below it (tablets and TVs), whichever leaves the bigger board. Only the see-through stick
## may lie over the board, when the player makes it bigger.
extends RefCounted

const Same := preload("res://scripts/shape/shape_layout.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")

## The project draws in the screen's own pixels (no stretch), so every size is a share of the control unit: the view's
## height, which is about as big in the hand on any pixel density. A view narrower than the phone this was drawn for
## (844 x 390) takes the share of its width instead.
const UNIT_HEIGHT_PER_WIDTH := 390.0 / 844.0
## Shares of the control unit. At 390 high: margin 8 px, stick column 105, Grab 133, Turn 68, all over the 48 px a
## child's finger needs; Turn stays over 48 px down to a view 640 x 360. The stick column is wide enough for the
## stick's ring with a margin on both sides.
const MARGIN := 0.02
const STICK_WIDTH := 0.27
const GRAB := 0.34
const TURN := 0.175
const TURN_GAP := 0.02
const GRAB_GAP := 0.04
const CLOCK_WIDTH := 0.36
const CLOCK_HEIGHT := 0.12
## The band below the field: a tablet's control unit is much bigger in the hand than a phone's, so Grab (and the
## stick's travel, a share of it) shrinks to about the phone's size on the glass, and the clock takes less height.
const BAND_GRAB := 0.21
const BAND_CLOCK_HEIGHT := 0.09
## A running puzzle's Back takes the top left corner, left of the board at every size and far over the stick's rest.
## Shares of the control unit, kept narrow and low enough for a phone's stick column and a tablet's top strip.
const BACK_WIDE := 0.18
const BACK_TALL := 0.1
## The least a child's finger hits, for a low screen.
const BACK_MIN_PX := 48.0

## The stick's travel, as a share of the Grab button's width: about 50 px on a phone, a small child's thumb roll.
const STICK_RADIUS_SHARE := 0.38

## Beside the field a thumb may land from the view's own left and bottom edges to this far across, and from this far
## down, in shares of the control unit: about where today's phone takes its direction pad. It may lie over the
## board, which takes no touch.
const LANDING_WIDTH := 0.83
const LANDING_TOP := 0.19

## A ring with no place on the screen shrinks by this much at a time until it has one.
const HOLD_STEP_PX := 1.0
## Less than this is a rounding error, not an overlap.
const TOUCH_SLACK_PX := 0.01

## The player's stick size, 1 for the normal one. It takes no room from the field.
var stick_size := 1.0
## The ring's radius as placed: the size's, or less on a screen with no place for it.
var _ring_px := 0.0
## A press here is Back's: it lies in the stick's room but puts no stick down.
var back := Rect2()
var board := Rect2()
var tray := Rect2()
var clock := Rect2()
## The stick's own part of the screen, free of the board: its column or its end of the band.
var stick := Rect2()
## The wider room a thumb may land in too; Back and the buttons win where they overlap it.
var landing := Rect2()
## Where the stick is drawn while nobody touches it.
var stick_rest := Vector2.ZERO
var grab := Rect2()
var turn_ccw := Rect2()
var turn_cw := Rect2()
## View px per field unit, and where the field's (0, 0) is on the view.
var px_per_unit := 0.0
var origin := Vector2.ZERO


static func of(view: Vector2, safe: Rect2, size: float = 1.0) -> Same:
	var out := Same.new()
	out.stick_size = size
	var unit := unit_of(view)
	var margin := MARGIN * unit
	# Beside the field: only the board and tray need the room between the columns.
	var right := (2.0 * TURN + TURN_GAP) * unit
	var between := Rect2(safe.position + Vector2(STICK_WIDTH * unit + 2.0 * margin, CLOCK_HEIGHT * unit + 2.0 * margin),
		safe.size - Vector2(STICK_WIDTH * unit + right + 4.0 * margin, CLOCK_HEIGHT * unit + 3.0 * margin))
	var parts := Constants.BOARD.merge(Constants.TRAY)
	# Above the band: the field's whole width and, downwards, all the pointer can reach, so that it never goes off
	# the screen or behind a button.
	var above := Rect2(safe.position + Vector2(0, BAND_CLOCK_HEIGHT * unit + 2.0 * margin),
		safe.size - Vector2(0, (BAND_CLOCK_HEIGHT + BAND_GRAB) * unit + 3.0 * margin))
	# The ring's resting place keeps clear of Back, so Back is placed first.
	out.back = back_rect(safe, unit)
	var reach := Rect2(0, Constants.BOARD.position.y, Constants.FIELD_SIZE.x,
		Constants.FIELD_SIZE.y - Constants.POINTER_RADIUS - Constants.BOARD.position.y)
	if _scale(above, reach) > _scale(between, parts):
		out._place_field(above, reach)
		out._place_clock(safe, unit, BAND_CLOCK_HEIGHT)
		out._place_band(safe, unit)
		out.landing = out._with_ring(Rect2(0, out.stick.position.y, out.stick.end.x, view.y - out.stick.position.y),
			margin)
	else:
		out._place_field(between, parts)
		out._place_clock(safe, unit, CLOCK_HEIGHT)
		out._place_columns(safe, unit)
		out.place_landing(view, unit)
	return out


## The control unit of a view, in its px.
static func unit_of(view: Vector2) -> float:
	return minf(view.y, view.x * UNIT_HEIGHT_PER_WIDTH)


## The ring's radius and the thumb's travel.
func stick_radius() -> float:
	return _ring_px


## The ring's resting place and radius; the tray, Back, Grab and the Turns must be placed. x is the wanted middle;
## a size with no clear place is held at the biggest that has one.
func place_rest(safe: Rect2, margin: float, x: float) -> void:
	_ring_px = STICK_RADIUS_SHARE * grab.size.x * stick_size
	stick_rest = _rest_for(safe, _ring_px + margin, x)
	while _ring_px > 0.0 and not _is_clear(safe, stick_rest, _ring_px + margin):
		_ring_px = maxf(0.0, _ring_px - HOLD_STEP_PX)
		stick_rest = _rest_for(safe, _ring_px + margin, x)


## Where a ring that needs "inset" around its middle rests: level with Grab's middle or higher so that it keeps the
## safe bottom, and only as far right as keeps it on the view, whose own left edge it may use. If that covers Back it
## goes down, as far as the safe bottom allows, then right.
func _rest_for(safe: Rect2, inset: float, x: float) -> Vector2:
	var lowest := safe.end.y - inset
	var at := Vector2(maxf(x, inset), minf(grab.get_center().y, lowest))
	if _covers(at, inset, back):
		var off_x := at.x - clampf(at.x, back.position.x, back.end.x)
		at.y = minf(back.end.y + sqrt(inset * inset - off_x * off_x), lowest)
	if _covers(at, inset, back):
		var off_y := at.y - clampf(at.y, back.position.y, back.end.y)
		at.x = back.end.x + sqrt(inset * inset - off_y * off_y)
	return at


func _is_clear(safe: Rect2, at: Vector2, inset: float) -> bool:
	if at.y - inset < safe.position.y - TOUCH_SLACK_PX:
		return false
	for part: Rect2 in [tray, back, grab, turn_ccw, turn_cw]:
		if _covers(at, inset, part):
			return false
	return true


static func _covers(at: Vector2, radius: float, part: Rect2) -> bool:
	return at.distance_to(at.clamp(part.position, part.end)) < radius - TOUCH_SLACK_PX


## The landing room beside the field; the Turns must be placed, as it stays left of them on a narrow screen.
func place_landing(view: Vector2, unit: float) -> void:
	var right := minf(LANDING_WIDTH * unit, turn_ccw.position.x - MARGIN * unit)
	var top := LANDING_TOP * unit
	landing = _with_ring(Rect2(0, top, right, view.y - top), MARGIN * unit)


## A thumb may land anywhere on the ring at rest, however big.
func _with_ring(room: Rect2, margin: float) -> Rect2:
	if _ring_px == 0.0:
		return room
	return room.merge(Rect2(stick_rest, Vector2.ZERO).grow(_ring_px + margin))


## Whether a press here may put the stick down, Back and the buttons aside.
func takes_stick(at: Vector2) -> bool:
	return stick.has_point(at) or landing.has_point(at)


static func back_rect(safe: Rect2, unit: float) -> Rect2:
	var wide := maxf(BACK_MIN_PX, BACK_WIDE * unit)
	var tall := maxf(BACK_MIN_PX, BACK_TALL * unit)
	return Rect2(safe.position + Vector2.ONE * MARGIN * unit, Vector2(wide, tall))


func at_field(point: Vector2) -> Vector2:
	return origin + point * px_per_unit


## The clock under Back, at its left, keeping its size: a board with a shelf has it there, where it covers no cell.
func clock_under_back(gap: float) -> void:
	clock.position = Vector2(back.position.x, back.end.y + gap)


## View px per field unit at which this part of the field just fits the room.
static func _scale(room: Rect2, span: Rect2) -> float:
	return minf(room.size.x / span.size.x, room.size.y / span.size.y)


## The board and tray keep their places in the field to each other, so one scale and offset carry the pointer.
## The span of the field is centered in the room.
func _place_field(room: Rect2, span: Rect2) -> void:
	px_per_unit = _scale(room, span)
	origin = room.position + (room.size - span.size * px_per_unit) / 2.0 - span.position * px_per_unit
	board = Rect2(at_field(Constants.BOARD.position), Constants.BOARD.size * px_per_unit)
	tray = Rect2(at_field(Constants.TRAY.position), Constants.TRAY.size * px_per_unit)


func _place_clock(safe: Rect2, unit: float, height: float) -> void:
	var clock_size := Vector2(CLOCK_WIDTH, height) * unit
	clock = Rect2(Vector2((board.position.x + tray.end.x - clock_size.x) / 2.0, safe.position.y + MARGIN * unit),
		clock_size)


## The stick has the left column, Grab the lower right corner and the two Turns sit side by side above it.
func _place_columns(safe: Rect2, unit: float) -> void:
	var margin := MARGIN * unit
	var corner := safe.end - Vector2.ONE * margin
	stick = Rect2(safe.position, Vector2(board.position.x - margin - safe.position.x, safe.size.y))
	place_corner(corner, Vector3(GRAB, TURN, TURN_GAP), unit)
	# Halfway from the safe edge to the board: a normal ring has the same margin on both sides.
	place_rest(safe, margin, (safe.position.x + board.position.x) / 2.0)


## Grab in this lower right corner and the two Turns side by side above it. "shares" are of the control unit: Grab's
## side, a Turn's side and the gap between the Turns.
func place_corner(corner: Vector2, shares: Vector3, unit: float) -> void:
	var side := Vector2.ONE * shares.x * unit
	grab = Rect2(corner - side, side)
	var turn := Vector2.ONE * shares.y * unit
	var row := grab.position.y - GRAB_GAP * unit - turn.y
	turn_cw = Rect2(Vector2(corner.x - turn.x, row), turn)
	turn_ccw = Rect2(Vector2(turn_cw.position.x - shares.z * unit - turn.x, row), turn)


## Grab in the lower right corner, the two Turns left of it, and the rest of the band for the stick.
func _place_band(safe: Rect2, unit: float) -> void:
	var margin := MARGIN * unit
	var corner := safe.end - Vector2.ONE * margin
	grab = Rect2(corner - Vector2.ONE * BAND_GRAB * unit, Vector2.ONE * BAND_GRAB * unit)
	var turn := Vector2.ONE * TURN * unit
	var row := grab.get_center().y - turn.y / 2.0
	turn_cw = Rect2(Vector2(grab.position.x - GRAB_GAP * unit - turn.x, row), turn)
	turn_ccw = Rect2(Vector2(turn_cw.position.x - TURN_GAP * unit - turn.x, row), turn)
	# Grab's mirror image in the lower left corner, further in for a ring bigger than Grab.
	place_rest(safe, margin, safe.position.x + margin + grab.size.x / 2.0)
	var top := minf(grab.position.y, stick_rest.y - stick_radius())
	stick = Rect2(safe.position.x, top, turn_ccw.position.x - margin - safe.position.x, safe.end.y - top)
