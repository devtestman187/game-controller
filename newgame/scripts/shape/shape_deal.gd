## Lays a puzzle's pieces in the tray at the start of a round: tallest first, in rows from the left. The game deals
## with deal(); the zoom's search (shape_fit.gd) holds one dealer and takes the same starts through many trays.
extends RefCounted

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Turned := preload("res://scripts/shape/shape_turned.gd")
const Try := preload("res://scripts/shape/shape_try.gd")
const Start := preload("res://scripts/shape/shape_start.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Same := preload("res://scripts/shape/shape_deal.gd")

var _puzzle: Puzzle
## By piece; 0 for one that is not turned at the start.
var _symmetry := PackedFloat64Array()
## By piece, its Turned by angle: each serves every drawing with that angle. Many repeat: a piece that is not turned
## has one, and a level whose least turn is half the piece's symmetry leaves two.
var _turned: Array[Dictionary] = []


func _init(puzzle: Puzzle) -> void:
	_puzzle = puzzle
	for piece in puzzle.pieces:
		_symmetry.append(piece.outline.symmetry_deg() if piece.rotated else 0.0)
		_turned.append({})


## The lies in the puzzle's order. "tray" is where to lay them, in field units; a phone's is the puzzle's own
## (shape_fit.gd).
static func deal(puzzle: Puzzle, rng: RandomNumberGenerator, tray: Rect2 = Constants.TRAY,
		attempts: int = Constants.DEAL_ATTEMPTS) -> Array[Lie]:
	var kept := Same.new(puzzle).best(Start.new(rng), tray, attempts)
	var lies: Array[Lie] = []
	for turned in kept.pieces:
		var lie := Lie.new()
		lie.angle_deg = turned.angle_deg
		lies.append(lie)
	kept.place(lies)
	return lies


## Start angles that do not fit the tray are drawn again; the drawing that sticks out least is kept, and is returned
## as it lies in this tray.
func best(start: Start, tray: Rect2, attempts: int) -> Try:
	var out: Try = null
	var out_overflow := INF
	for attempt in attempts:
		if attempt == start.tries.size():
			start.tries.append(_draw(start.rng))
		var one := start.tries[attempt]
		var overflow := one.lay(tray, out_overflow)
		if overflow < out_overflow:
			out = one
			out_overflow = overflow
		if out_overflow <= 0:
			break
	return out


func _draw(rng: RandomNumberGenerator) -> Try:
	var turned: Array[Turned] = []
	for i in _puzzle.pieces.size():
		var angle := _start_angle(i, rng)
		if not _turned[i].has(angle):
			_turned[i][angle] = Turned.new(_puzzle.pieces[i].outline, angle)
		turned.append(_turned[i][angle])
	return Try.new(turned)


## A turned piece starts off by the level's angle or more, to either side; the others at their target angle.
func _start_angle(index: int, rng: RandomNumberGenerator) -> float:
	var angle := _puzzle.pieces[index].target_angle_deg
	var symmetry := _symmetry[index]
	if symmetry != 0:
		# No piece can be further off than half its symmetry.
		var least := minf(Constants.LEVEL_START_DEG[_puzzle.level], symmetry / 2)
		var error := least + rng.randf() * (symmetry / 2 - least)
		angle += error if rng.randi() % 2 == 0 else -error
	return fposmod(angle, 360.0)


## Sets each lie's place and layer from its angle and returns how far the rows stick out of the tray (shape_try.gd).
## The puzzle checker lays recorded angles through it too.
static func lay_rows(puzzle: Puzzle, lies: Array[Lie], tray: Rect2 = Constants.TRAY) -> float:
	var turned: Array[Turned] = []
	for i in lies.size():
		turned.append(Turned.new(puzzle.pieces[i].outline, lies[i].angle_deg))
	var one := Try.new(turned)
	var overflow := one.lay(tray)
	one.place(lies)
	return overflow
