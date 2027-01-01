## Every number of the Shape Race rules. Where today's settings.dart has a setting, the name is the same. Lengths are
## field units: the field is 160 x 90, y grows downwards.
extends RefCounted

## A drop snaps when the piece is this close to the target's angle, either way (today's default).
const ANGLE_TOLERANCE_DEG := 15.0
## A drop snaps when the piece is this close to the target, as a share of the piece's diameter (today's default).
const POSITION_TOLERANCE := 0.25
## How fast a turn button turns a held piece (today's default).
const ROTATION_SPEED_DEG_PER_S := 180.0
## A right stick pushed sideways less than this turns nothing (today's default).
const STICK_DEAD_ZONE := 0.15
## The pickup reach is multiplied by this (today's default).
const PICKUP_RANGE := 1.0
## A round lasts this long (today's timeLimitS).
const TIME_LIMIT_S := 120.0
## The clock warns below this many seconds left (today's warningS).
const WARNING_S := 15.0
## A piece held this long shows where it fits (today's hintDelayS).
const HINT_DELAY_S := 10.0

## The speed of the pointer at full push.
const POINTER_SPEED_PER_S := 48.0
## How close the pointer's middle may come to the field's edge.
const POINTER_RADIUS := 2.6
## A piece is reached from this far beyond its outline.
const PICKUP_REACH := POINTER_RADIUS * 1.3
## The body over the pointer reaches too; it is this many reaches above it.
const BODY_STAND_SHARE := 1.35
## A right stick pushed fully turns this many times as fast as a button.
const STICK_TURN_FACTOR := 1.5
## A longer step counts as this long, so a stall cannot carry a piece across the board.
const MAX_STEP_S := 0.1

## Several hands start this far above each other, or closer when so many would not fit: a little more than a ring is
## wide, so that every head is seen.
const HAND_GAP := 12.0
## A held piece looks middling from this many square board units, and heavy from the other.
const MIDDLE_FROM_AREA := 90.0
const HEAVY_FROM_AREA := 200.0

## A match ends for the other side when a whole side has been away this long, as in Rally's wait.
const AWAY_LIMIT_S := 30.0

const FIELD_SIZE := Vector2(160, 90)
## The strip along the top is for the clock; nothing goes into it.
const FIELD_TOP := 10.0
## Where the outlines are. A puzzle's board units start at its top left.
const BOARD := Rect2(16, 13, 80, 72)
## Where the pieces start.
const TRAY := Rect2(102, 13, 54, 72)
const TRAY_GAP := 2.0
## The pointer's x at the start, beside the board.
const START_X := 8.0
## Start angles are drawn again this often when the pieces do not fit the tray.
const DEAL_ATTEMPTS := 60
## A round starts as one of the starts 0 up to this; the puzzle checker proves every one of them.
const TRAY_START_COUNT := 200
## The least a turned piece starts away from a correct angle, so that it does not look almost right.
const LEVEL_START_DEG: Dictionary[String, float] = {"easy": 30.0, "medium": 60.0, "hard": 90.0}

## The most turns of a full circle tried when looking for a shape's symmetry.
const SYMMETRY_MAX_TURNS := 12
## How far a turned corner may miss its partner and count as symmetric, as a share of the radius.
const SYMMETRY_TOLERANCE := 0.02
## The same for another piece's corner, as a share of the diameter: such pieces fill each other's targets.
const TWIN_TOLERANCE := 0.03
