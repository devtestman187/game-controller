## Lays a puzzle's pieces in the tray at the start of a round: tallest first, in rows from the left.
extends RefCounted

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")


## The lies in the puzzle's order. Start angles that do not fit the tray are drawn again; the layout that sticks out
## least is kept. "tray" is where to lay them, in field units; a phone's is the puzzle's own (shape_fit.gd).
static func deal(puzzle: Puzzle, rng: RandomNumberGenerator, tray: Rect2 = Constants.TRAY,
		attempts: int = Constants.DEAL_ATTEMPTS) -> Array[Lie]:
	var best: Array[Lie] = []
	var best_overflow := INF
	for attempt in attempts:
		var lies: Array[Lie] = []
		for piece in puzzle.pieces:
			var lie := Lie.new()
			lie.angle_deg = _start_angle(piece, puzzle.level, rng)
			lies.append(lie)
		var overflow := lay_rows(puzzle, lies, tray)
		if overflow < best_overflow:
			best = lies
			best_overflow = overflow
		if best_overflow <= 0:
			break
	return best


## A turned piece starts off by the level's angle or more, to either side; the others at their target angle.
static func _start_angle(piece: Piece, level: String, rng: RandomNumberGenerator) -> float:
	var angle := piece.target_angle_deg
	var symmetry := piece.outline.symmetry_deg()
	if piece.rotated and symmetry != 0:
		# No piece can be further off than half its symmetry.
		var least := minf(Constants.LEVEL_START_DEG[level], symmetry / 2)
		var error := least + rng.randf() * (symmetry / 2 - least)
		angle += error if rng.randi() % 2 == 0 else -error
	return fposmod(angle, 360.0)


## Sets each lie's place and layer from its angle and returns how far the rows stick out below the tray, or a piece
## wider than a row past its right side. The puzzle checker lays recorded angles through it too.
static func lay_rows(puzzle: Puzzle, lies: Array[Lie], tray: Rect2 = Constants.TRAY) -> float:
	# Each box is [left, top, width, height].
	var boxes: Array[PackedFloat64Array] = []
	var order: Array[int] = []
	for i in lies.size():
		boxes.append(puzzle.pieces[i].outline.exact_bounds(lies[i].angle_deg))
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		return boxes[a][3] > boxes[b][3] or (boxes[a][3] == boxes[b][3] and a < b))
	var left := tray.position.x + Constants.TRAY_GAP
	var right := tray.end.x - Constants.TRAY_GAP
	var bottom := tray.end.y - Constants.TRAY_GAP
	var x := left
	var y := tray.position.y + Constants.TRAY_GAP
	var row_height := 0.0
	var overflow := -INF
	for layer in order.size():
		var i := order[layer]
		var box := boxes[i]
		if x + box[2] > right and x > left:
			x = left
			y += row_height + Constants.TRAY_GAP
			row_height = 0.0
		overflow = maxf(overflow, maxf(y + box[3] - bottom, x + box[2] - right))
		# Past the bottom a piece overlaps the row above rather than leave the tray.
		var top := maxf(tray.position.y, minf(y, bottom - box[3]))
		lies[i].pos = Vector2(x - box[0], top - box[1])
		lies[i].layer = layer
		x += box[2] + Constants.TRAY_GAP
		row_height = maxf(row_height, box[3])
	return overflow
