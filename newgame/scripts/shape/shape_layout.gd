## Where everything of the Shape Race screen goes, from the view and its safe part. The room for the controls is
## reserved first, so no control ever lies on the board or the tray; those two get all the rest. The controls go
## beside the field (wide phones) or in a band below it (tablets and TVs), whichever leaves the bigger board.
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

## The player's stick size, 1 for the normal one. A bigger ring takes what room it needs from the field.
var stick_size := 1.0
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
	var unit := minf(view.y, view.x * UNIT_HEIGHT_PER_WIDTH)
	var margin := MARGIN * unit
	# Beside the field: only the board and tray need the room between the columns.
	var right := (2.0 * TURN + TURN_GAP) * unit
	# What a big ring needs beyond the stick's column, and beyond the band's height below.
	var wider := maxf(0.0, 2.0 * STICK_RADIUS_SHARE * size * GRAB * unit - STICK_WIDTH * unit)
	var taller := maxf(0.0, 2.0 * STICK_RADIUS_SHARE * size * BAND_GRAB * unit - BAND_GRAB * unit)
	var between := Rect2(safe.position + Vector2(STICK_WIDTH * unit + 2.0 * margin + wider,
		CLOCK_HEIGHT * unit + 2.0 * margin),
		safe.size - Vector2(STICK_WIDTH * unit + right + 4.0 * margin + wider, CLOCK_HEIGHT * unit + 3.0 * margin))
	var parts := Constants.BOARD.merge(Constants.TRAY)
	# Above the band: the field's whole width and, downwards, all the pointer can reach, so that it never goes off
	# the screen or behind a button.
	var above := Rect2(safe.position + Vector2(0, BAND_CLOCK_HEIGHT * unit + 2.0 * margin),
		safe.size - Vector2(0, (BAND_CLOCK_HEIGHT + BAND_GRAB) * unit + 3.0 * margin + taller))
	var reach := Rect2(0, Constants.BOARD.position.y, Constants.FIELD_SIZE.x,
		Constants.FIELD_SIZE.y - Constants.POINTER_RADIUS - Constants.BOARD.position.y)
	if _scale(above, reach) > _scale(between, parts):
		out._place_field(above, reach)
		out._place_clock(safe, unit, BAND_CLOCK_HEIGHT)
		out._place_band(safe, unit)
		out.landing = Rect2(0, out.stick.position.y, out.stick.end.x, view.y - out.stick.position.y)
	else:
		out._place_field(between, parts)
		out._place_clock(safe, unit, CLOCK_HEIGHT)
		out._place_columns(safe, unit)
		out.place_landing(view, unit)
	out.back = back_rect(safe, unit)
	return out


## The ring's radius and the thumb's travel.
func stick_radius() -> float:
	return STICK_RADIUS_SHARE * grab.size.x * stick_size


## The resting place at x, level with Grab's middle or higher, so that the whole ring is on the screen.
func place_rest(safe: Rect2, margin: float, x: float) -> void:
	var inset := stick_radius() + margin
	stick_rest = Vector2(maxf(x, safe.position.x + inset), minf(grab.get_center().y, safe.end.y - inset))


## The landing room beside the field; the Turns must be placed, as it stays left of them on a narrow screen.
func place_landing(view: Vector2, unit: float) -> void:
	var right := minf(LANDING_WIDTH * unit, turn_ccw.position.x - MARGIN * unit)
	var top := LANDING_TOP * unit
	landing = Rect2(0, top, right, view.y - top)


## Whether a press here may put the stick down, Back and the buttons aside.
func takes_stick(at: Vector2) -> bool:
	return stick.has_point(at) or landing.has_point(at)


static func back_rect(safe: Rect2, unit: float) -> Rect2:
	var wide := maxf(BACK_MIN_PX, BACK_WIDE * unit)
	var tall := maxf(BACK_MIN_PX, BACK_TALL * unit)
	return Rect2(safe.position + Vector2.ONE * MARGIN * unit, Vector2(wide, tall))


func at_field(point: Vector2) -> Vector2:
	return origin + point * px_per_unit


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
	grab = Rect2(corner - Vector2.ONE * GRAB * unit, Vector2.ONE * GRAB * unit)
	# Halfway from the safe edge to the board, so the ring has the same margin on both sides.
	place_rest(safe, margin, (safe.position.x + board.position.x) / 2.0)
	var turn := Vector2.ONE * TURN * unit
	var row := grab.position.y - GRAB_GAP * unit - turn.y
	turn_cw = Rect2(Vector2(corner.x - turn.x, row), turn)
	turn_ccw = Rect2(Vector2(turn_cw.position.x - TURN_GAP * unit - turn.x, row), turn)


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
