## One player's hand on a board: where it points, what it holds and what a character shows of it. The board it
## belongs to (shape_board.gd) writes it; everyone else only reads.
extends RefCounted

const Outline := preload("res://scripts/shape/shape_outline.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")

## How heavy the held piece looks, from its area.
enum Weight { LIGHT, MIDDLE, HEAVY }
## The last thing that happened to this hand. DROPPED: a piece was let go without being judged or off the board.
enum Happening { NONE, PLACED, WRONG, DROPPED }

var pointer: Vector2
## The index of the piece in hand, or -1.
var held: int = -1
## Of the piece in hand; says nothing while the hand is empty.
var weight: Weight = Weight.LIGHT
## Whether the piece in hand turned in the last step.
var turning: bool = false
var last: Happening = Happening.NONE
## Grows with every happening, so that the same one twice is seen twice.
var happenings: int = 0
## Grows with every press of Grab that found no piece in reach; only the play stats read it.
var empty_grabs: int = 0
## true: the player is gone; the hand does nothing until they are back.
var away: bool = false
## The index of the target to light up for the piece in hand, or -1.
var hint_slot: int = -1
## How long the piece in hand has been held.
var held_s: float = 0.0
## From the held piece's middle to the pointer.
var grip: Vector2 = Vector2.ZERO
var grab_down: bool = false
## The board's answer to cell_for(), with the pointer and the board's changes() it was worked out for.
var cell: int = -1
var cell_at: Vector2 = Vector2.INF
var cell_changes: int = -1


func note(happening: Happening) -> void:
	last = happening
	happenings += 1


## In square board units.
static func area_of(outline: Outline) -> float:
	if outline.kind == Outline.Kind.CIRCLE:
		return PI * outline.radius * outline.radius
	var twice := 0.0
	var corners := outline.points
	for i in corners.size():
		twice += corners[i].cross(corners[(i + 1) % corners.size()])
	return absf(twice) / 2


static func weight_of(area: float) -> Weight:
	if area < Constants.MIDDLE_FROM_AREA:
		return Weight.LIGHT
	return Weight.MIDDLE if area < Constants.HEAVY_FROM_AREA else Weight.HEAVY
