## The tray half of the fit rule (the port of parts of puzzle_rule_fit.dart): the pieces stick out of the tray at the
## first start, and at every start no box leaves the tray or covers another. The messages are the Dart ones, word for
## word. The pieces are laid by the game's own packing (shape_deal.gd).
extends RefCounted

const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const Facts := preload("res://scripts/shape/rules/check_facts.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Deal := preload("res://scripts/shape/shape_deal.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")

## Every puzzle must fit the tray at the starts 0 up to this.
const TRAY_START_COUNT := Constants.TRAY_START_COUNT
## The start the overflow is measured at, as today's checker does.
const OVERFLOW_START := 1
## How far past an edge, in board units, still counts as inside: rounding of turned corners.
const TRAY_SLACK := 0.01


## The pieces as they lie in the tray at a start: at its recorded angles, or, with no recording, drawn from a generator
## seeded with the start's number.
static func lies(puzzle: Puzzle, facts: Facts, start: int) -> Array[Lie]:
	if facts.starts.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = start
		return Deal.deal(puzzle, rng)
	var out: Array[Lie] = []
	for angle: float in facts.starts[start]:
		var lie := Lie.new()
		lie.angle_deg = angle
		out.append(lie)
	Deal.lay_rows(puzzle, out)
	return out


static func overflow(puzzle: Puzzle, facts: Facts) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	var tray := Constants.TRAY
	var past := 0.0
	for box in _boxes(puzzle, facts, OVERFLOW_START):
		var near := maxf(tray.position.x - box.position.x, tray.position.y - box.position.y)
		past = maxf(past, maxf(near, maxf(box.end.x - tray.end.x, box.end.y - tray.end.y)))
	if past > TRAY_SLACK:
		issues.append(RuleIssue.new("fit", "",
			("%s: the pieces are %.1f units too big for the tray on one board. "
			+ "Make a piece smaller, or fewer pieces big.") % [puzzle.id, past]))
	return issues


## Each pair and each piece is reported once, at the first start that shows it.
static func starts(puzzle: Puzzle, facts: Facts) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	var overlapping: Dictionary[Vector2i, bool] = {}
	var outside: Dictionary[int, bool] = {}
	for start in TRAY_START_COUNT:
		var boxes := _boxes(puzzle, facts, start)
		for a in boxes.size():
			for b in range(a + 1, boxes.size()):
				var pair := Vector2i(a, b)
				if overlapping.has(pair) or not boxes[a].grow(-TRAY_SLACK).intersects(boxes[b].grow(-TRAY_SLACK)):
					continue
				overlapping[pair] = true
				issues.append(_overlap(puzzle, pair, start))
		for i in boxes.size():
			if outside.has(i) or _inside(boxes[i]):
				continue
			outside[i] = true
			issues.append(_leaves(puzzle, i, start))
	return issues


## The box around each piece where it lies, in field units, in the pieces' order.
static func _boxes(puzzle: Puzzle, facts: Facts, start: int) -> Array[Rect2]:
	var laid := lies(puzzle, facts, start)
	var out: Array[Rect2] = []
	for i in laid.size():
		var box := puzzle.pieces[i].outline.bounds(laid[i].angle_deg)
		box.position += laid[i].pos
		out.append(box)
	return out


static func _inside(box: Rect2) -> bool:
	var room := Constants.TRAY.grow(TRAY_SLACK)
	return (box.position.x >= room.position.x and box.position.y >= room.position.y
		and box.end.x < room.end.x and box.end.y < room.end.y)


static func _overlap(puzzle: Puzzle, pair: Vector2i, start: int) -> RuleIssue:
	var one := puzzle.pieces[pair.x]
	return RuleIssue.new("fit", one.id,
		("%s/%s: at start %d its tray box overlaps \"%s\"'s, and two boxes may not overlap at any start from 0 to %d. "
		+ "Make one of them smaller, or fewer pieces big.")
		% [puzzle.id, one.id, start, puzzle.pieces[pair.y].id, TRAY_START_COUNT - 1])


static func _leaves(puzzle: Puzzle, index: int, start: int) -> RuleIssue:
	var piece := puzzle.pieces[index]
	return RuleIssue.new("fit", piece.id,
		("%s/%s: at start %d its tray box leaves the tray, and it must fit at every start from 0 to %d. "
		+ "Make it smaller, or fewer pieces big.") % [puzzle.id, piece.id, start, TRAY_START_COUNT - 1])
