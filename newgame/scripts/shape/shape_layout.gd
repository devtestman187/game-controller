## Where everything of the Shape Race screen goes, from the view and its safe part. The thumbs' columns at the sides
## are reserved first, so no control ever lies on the board or the tray; those two get all the rest.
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

var board := Rect2()
var tray := Rect2()
var clock := Rect2()
## Where a finger may put the floating stick down.
var stick := Rect2()
var grab := Rect2()
var turn_ccw := Rect2()
var turn_cw := Rect2()
## View px per field unit, and where the field's (0, 0) is on the view.
var px_per_unit := 0.0
var origin := Vector2.ZERO


static func of(view: Vector2, safe: Rect2) -> Same:
	var out := Same.new()
	var unit := minf(view.y, view.x * UNIT_HEIGHT_PER_WIDTH)
	out._place_field(safe, unit)
	out._place_controls(safe, unit)
	return out


func at_field(point: Vector2) -> Vector2:
	return origin + point * px_per_unit


## The board and tray keep their places in the field to each other, so one scale and offset carry the pointer.
func _place_field(safe: Rect2, unit: float) -> void:
	var margin := MARGIN * unit
	var right := (2.0 * TURN + TURN_GAP) * unit
	var field := Constants.BOARD.merge(Constants.TRAY)
	var room := Rect2(safe.position + Vector2(STICK_WIDTH * unit + 2.0 * margin, CLOCK_HEIGHT * unit + 2.0 * margin),
		safe.size - Vector2((STICK_WIDTH * unit) + right + 4.0 * margin, CLOCK_HEIGHT * unit + 3.0 * margin))
	px_per_unit = minf(room.size.x / field.size.x, room.size.y / field.size.y)
	var used := field.size * px_per_unit
	origin = room.position + (room.size - used) / 2.0 - field.position * px_per_unit
	board = Rect2(at_field(Constants.BOARD.position), Constants.BOARD.size * px_per_unit)
	tray = Rect2(at_field(Constants.TRAY.position), Constants.TRAY.size * px_per_unit)


func _place_controls(safe: Rect2, unit: float) -> void:
	var margin := MARGIN * unit
	var corner := safe.end - Vector2.ONE * margin
	var clock_size := Vector2(CLOCK_WIDTH, CLOCK_HEIGHT) * unit
	clock = Rect2(Vector2((board.position.x + tray.end.x - clock_size.x) / 2.0, safe.position.y + margin), clock_size)
	stick = Rect2(safe.position, Vector2(board.position.x - margin - safe.position.x, safe.size.y))
	grab = Rect2(corner - Vector2.ONE * GRAB * unit, Vector2.ONE * GRAB * unit)
	var turn := Vector2.ONE * TURN * unit
	var row := grab.position.y - GRAB_GAP * unit - turn.y
	turn_cw = Rect2(Vector2(corner.x - turn.x, row), turn)
	turn_ccw = Rect2(Vector2(turn_cw.position.x - TURN_GAP * unit - turn.x, row), turn)
