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

## A press here is Back's: it lies in the stick's room but puts no stick down.
var back := Rect2()
var board := Rect2()
var tray := Rect2()
var clock := Rect2()
## Where a finger may put the floating stick down.
var stick := Rect2()
## Where the stick is drawn while nobody touches it.
var stick_rest := Vector2.ZERO
var grab := Rect2()
var turn_ccw := Rect2()
var turn_cw := Rect2()
## View px per field unit, and where the field's (0, 0) is on the view.
var px_per_unit := 0.0
var origin := Vector2.ZERO


static func of(view: Vector2, safe: Rect2) -> Same:
	var out := Same.new()
	var unit := minf(view.y, view.x * UNIT_HEIGHT_PER_WIDTH)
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
	var reach := Rect2(0, Constants.BOARD.position.y, Constants.FIELD_SIZE.x,
		Constants.FIELD_SIZE.y - Constants.POINTER_RADIUS - Constants.BOARD.position.y)
	if _scale(above, reach) > _scale(between, parts):
		out._place_field(above, reach)
		out._place_clock(safe, unit, BAND_CLOCK_HEIGHT)
		out._place_band(safe, unit)
	else:
		out._place_field(between, parts)
		out._place_clock(safe, unit, CLOCK_HEIGHT)
		out._place_columns(safe, unit)
	out.back = back_rect(safe, unit)
	return out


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
	stick_rest = Vector2((safe.position.x + board.position.x) / 2.0, grab.get_center().y)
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
	stick = Rect2(safe.position.x, grab.position.y, turn_ccw.position.x - margin - safe.position.x,
		safe.end.y - grab.position.y)
	# Grab's mirror image in the lower left corner.
	stick_rest = Vector2(safe.position.x + margin + grab.size.x / 2.0, grab.get_center().y)
