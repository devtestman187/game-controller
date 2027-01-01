## The shelf at the right of one board's puzzle: one square cell a piece, all equal, filled row by row from the top,
## pieces of one shape side by side. Sums only: no nodes. Its rects are in the units it was built in, view points or,
## after in_field(), field units.
extends RefCounted

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const Same := preload("res://scripts/shape/shape_shelf.gd")

## The control unit is a view's height on the 440 point phone these sizes were drawn on (shape_layout.gd).
const DRAWN_UNIT := 440.0
## The most a cell is (more only where the floor below is higher: a tablet), the wood around the cells and between them, and between shelf and puzzle, as shares of the unit.
const CELL_SHARE := 74.0 / DRAWN_UNIT
const PAD_SHARE := 6.0 / DRAWN_UNIT
const GAP_SHARE := 4.0 / DRAWN_UNIT
const BETWEEN_SHARE := 8.0 / DRAWN_UNIT
## The least a cell is, as a share of the view's height: 48 points on a 640 x 360 phone, 58.7 on 956 x 440, 111.2 on a
## 1194 x 834 tablet.
const LEAST_SHARE := 48.0 / 360.0
## Each side of a picture's cell that stays free.
const MARGIN_SHARE := 0.08
## Two polygons with as many corners are one shape when their long side over their short side differs by less.
const ALIKE_SHARE := 0.1

var columns := 0
var cell := 0.0
## View points per board unit of the puzzle beside this shelf.
var puzzle_scale := 0.0
var rect := Rect2()
## The cells' squares, row by row.
var cells: Array[Rect2] = []
## By cell, the piece that belongs in it, by its index in the puzzle.
var pieces: Array[int] = []


## The pieces in the cells' order: shapes in the order they first appear, the larger first within a shape.
static func order(puzzle: Puzzle) -> Array[int]:
	var shapes := _shapes(puzzle)
	var out: Array[int] = []
	out.assign(range(puzzle.pieces.size()))
	out.sort_custom(func(a: int, b: int) -> bool:
		if shapes[a] != shapes[b]:
			return shapes[a] < shapes[b]
		var first := puzzle.pieces[a].outline.radius
		var second := puzzle.pieces[b].outline.radius
		return first > second if first != second else a < b)
	return out


## The shelf for this puzzle in this room, at (0, 0). "picture" is the puzzle's size in board units. One column or two,
## whichever leaves the puzzle larger, one on a tie; more only when two cannot hold the least cell.
static func of(puzzle: Puzzle, picture: Vector2, room: Vector2, unit: float, view_height: float) -> Same:
	var count := puzzle.pieces.size()
	var least := LEAST_SHARE * view_height
	var most := maxf(CELL_SHARE * unit, least)
	var best: Same = null
	for across in range(1, count + 1):
		if across > 2 and best != null:
			break
		var one := _with_columns(count, across, room.y, unit, most)
		if one.cell < least and across < count:
			continue
		one.puzzle_scale = minf((room.x - one.rect.size.x - BETWEEN_SHARE * unit) / picture.x, room.y / picture.y)
		if best == null or one.puzzle_scale > best.puzzle_scale + 0.000001:
			best = one
	best.pieces = order(puzzle)
	return best


static func _with_columns(count: int, across: int, height: float, unit: float, most: float) -> Same:
	return grid(count, across, minf(most, cell_in(height, ceili(count / float(across)), unit)), unit)


## The cells of this side, filled row by row, so many across, with their gaps and the wood around them, at (0, 0).
static func grid(count: int, across: int, side: float, unit: float) -> Same:
	var pad := PAD_SHARE * unit
	var step := side + GAP_SHARE * unit
	var out := Same.new()
	out.columns = across
	out.cell = side
	out.rect.size = Vector2(across, ceili(count / float(across))) * step + Vector2.ONE * (2.0 * pad - GAP_SHARE * unit)
	for i in count:
		var at := Vector2.ONE * pad + Vector2(i % across, floori(i / float(across))) * step
		out.cells.append(Rect2(at, Vector2.ONE * side))
	return out


## The side of a cell when so many of them, their gaps and the wood at both ends fill this length.
static func cell_in(length: float, many: int, unit: float) -> float:
	return (length - 2.0 * PAD_SHARE * unit - (many - 1) * GAP_SHARE * unit) / many


## By piece, the units per board unit of its picture in a cell of this side. Within a shape the sizes are true to each
## other; a smaller shape is shown larger than true, by the square root. A picture fits its cell at every angle.
static func picture_scales(puzzle: Puzzle, side: float) -> PackedFloat64Array:
	var shapes := _shapes(puzzle)
	var widest: Dictionary[int, float] = {}
	var biggest := 0.0
	for i in puzzle.pieces.size():
		var radius := puzzle.pieces[i].outline.radius
		widest[shapes[i]] = maxf(widest.get(shapes[i], 0.0), radius)
		biggest = maxf(biggest, radius)
	var inner := side * (1.0 - 2.0 * MARGIN_SHARE)
	var out := PackedFloat64Array()
	for i in puzzle.pieces.size():
		var group := widest[shapes[i]]
		out.append(inner / (2.0 * group) * sqrt(group / biggest))
	return out


## By piece, the number of its shape, counted in the order the shapes first appear.
static func _shapes(puzzle: Puzzle) -> PackedInt32Array:
	var seen: Array[Outline] = []
	var out := PackedInt32Array()
	for piece in puzzle.pieces:
		var found := seen.find_custom(func(other: Outline) -> bool: return _alike(other, piece.outline))
		if found < 0:
			found = seen.size()
			seen.append(piece.outline)
		out.append(found)
	return out


static func _alike(a: Outline, b: Outline) -> bool:
	if a.kind == Outline.Kind.CIRCLE or b.kind == Outline.Kind.CIRCLE:
		return a.kind == b.kind
	if a.points.size() != b.points.size():
		return false
	return absf(_long(a) - _long(b)) < ALIKE_SHARE * _long(a)


## The long side over the short side of the box around the outline as it is drawn.
static func _long(outline: Outline) -> float:
	var box := outline.bounds(0.0).size
	return maxf(box.x, box.y) / minf(box.x, box.y)


## Puts the shelf's top left corner here.
func move_to(at: Vector2) -> void:
	var by := at - rect.position
	rect.position = at
	for i in cells.size():
		cells[i].position += by


## This shelf in field units, for a view where the field's (0, 0) is at "origin".
func in_field(origin: Vector2, px_per_unit: float) -> Same:
	var out := Same.new()
	out.columns = columns
	out.cell = cell / px_per_unit
	out.pieces = pieces
	out.rect = _to_field(rect, origin, px_per_unit)
	for one in cells:
		out.cells.append(_to_field(one, origin, px_per_unit))
	return out


static func _to_field(box: Rect2, origin: Vector2, px_per_unit: float) -> Rect2:
	return Rect2((box.position - origin) / px_per_unit, box.size / px_per_unit)


## The cell whose square holds the point, or -1.
func cell_at(at: Vector2) -> int:
	return cells.find_custom(func(one: Rect2) -> bool: return one.has_point(at))
