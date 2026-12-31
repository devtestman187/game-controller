## Where the cars wait for the start. The rules put them there and the drawn grid boxes read the same places.
extends RefCounted

const Rules := preload("res://scripts/rally/rally_rules.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")


## A place along the loop (negative is behind the line) and to the right of the road's middle, in tiles.
class Spot extends RefCounted:
	var progress: float
	var lateral: float


## The place of the car in seat `slot` (from 0). With a start row each car has its own row; with IN_PAIRS the seats
## fill rows two by two.
static func spot(slot: int, start_row: int) -> Spot:
	var paired := start_row == RallySlot.IN_PAIRS
	var row := slot >> 1 if paired else start_row
	# Left and right in turn: within a row of a pair, or row by row where each car has its own.
	var lane := -1.0 if (slot if paired else start_row) % 2 == 0 else 1.0
	var first := Rules.GRID_FIRST_ROW_TILES if paired else Rules.ONE_PER_ROW_FIRST_ROW_TILES
	var apart := Rules.GRID_ROW_SPACING_TILES if paired else Rules.ONE_PER_ROW_SPACING_TILES
	var out := Spot.new()
	out.progress = -(first + row * apart)
	out.lateral = lane * (Rules.GRID_LANE_OFFSET_TILES if paired else Rules.ONE_PER_ROW_LANE_OFFSET_TILES)
	return out
