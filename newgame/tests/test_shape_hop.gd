## The flat pieces' hop at the start of the ending: what lies on a piece rides along, so no piece ever goes above one
## that lies on it (the robot's eyes stay over its head, the head's hop or not).
extends "res://tests/reveal_case.gd"

const Piece := preload("res://scripts/shape/shape_piece.gd")

const STEP_S := 1.0 / 60.0
## The last pop ends 1.01 s in: it begins at 0.28 + 0.45 at the latest and lasts 0.28.
const HOP_OVER_S := 1.01
## With a model the pieces start toward the model's own depths as the rise begins, which may reorder them: that is the
## rise, not the hop.
const RISE_AT_S := 0.95
## One unit between the points that look for an overlap; off the whole numbers, where pieces share their edges.
const SAMPLE := 1.0
const SAMPLE_OFF := Vector2(0.37, 0.41)


## Whether two pieces at their targets cover a common patch, found by points inside both.
func _covers(a: Piece, b: Piece) -> bool:
	var box_a := a.outline.bounds(a.target_angle_deg)
	box_a.position += a.target
	var box_b := b.outline.bounds(b.target_angle_deg)
	box_b.position += b.target
	var both := box_a.intersection(box_b)
	var hits := 0
	for x in int(ceil(both.size.x / SAMPLE)):
		for y in int(ceil(both.size.y / SAMPLE)):
			var at := both.position + SAMPLE_OFF + Vector2(x, y) * SAMPLE
			hits += int(a.outline.contains(at, a.target, a.target_angle_deg)
				and b.outline.contains(at, b.target, b.target_angle_deg))
	return hits >= 2


## The pairs of ids (under, on): a later piece of the puzzle that covers an earlier one lies on it.
func _lying(puzzle: Puzzle) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for on in puzzle.pieces.size():
		for under in on:
			if _covers(puzzle.pieces[under], puzzle.pieces[on]):
				out.append(Vector2i(under, on))
	return out


## The pieces placed in the order of these indices.
func _placed_in(puzzle: Puzzle, order: Array[int]) -> Done:
	var out := Done.new()
	out.puzzle_id = puzzle.id
	for i in order:
		var piece := puzzle.pieces[i]
		out.pieces.append(Placed.new(piece, BOARD_AT + piece.target, piece.target_angle_deg))
	return out


## First to last, last to first, and every other one before the rest.
func _orders(count: int) -> Array:
	var forward: Array[int] = []
	var mixed: Array[int] = []
	for i in count:
		forward.append(i)
	for i in range(1, count, 2):
		mixed.append(i)
	for i in range(0, count, 2):
		mixed.append(i)
	var backward := forward.duplicate()
	backward.reverse()
	return [forward, backward, mixed]


## The height of a piece's back on the stand.
func _height(reveal: Reveal, done: Done, id: String) -> float:
	return _on_stand(reveal, _node(reveal, done, id)).origin.z


## The first moment a piece is not under one that lies on it, in words, or "".
func _first_fault(puzzle: Puzzle, order: Array[int], lying: Array[Vector2i], with_model: bool) -> String:
	var done := _placed_in(puzzle, order)
	var reveal := await _reveal(puzzle, done, with_model)
	var fault := ""
	var until := RISE_AT_S if with_model else HOP_OVER_S
	for step in int(ceil(until / STEP_S)) + 1:
		var t := minf(step * STEP_S, until)
		reveal.pose(t)
		for pair in lying:
			var under := puzzle.pieces[pair.x].id
			var on := puzzle.pieces[pair.y].id
			var low := _height(reveal, done, under)
			var high := _height(reveal, done, on)
			if fault == "" and high <= low:
				fault = "%s %s at %.3f s: %s at %.2f, %s on it at %.2f" % [puzzle.id, order, t, under, low, on, high]
	unmount()
	return fault


func test_no_piece_goes_above_one_that_lies_on_it() -> void:
	var loader := Loader.new()
	var pairs := 0
	for id in loader.library_ids():
		var puzzle := _puzzle(id)
		var lying := _lying(puzzle)
		pairs += lying.size()
		for order: Array[int] in _orders(puzzle.pieces.size()):
			for with_model: bool in [true, false]:
				var fault := await _first_fault(puzzle, order, lying, with_model)
				check(fault == "", fault)
	check(pairs > 20, "pairs of a piece lying on another: got %d" % pairs)


## The fish's eye lies on its body. Placed first to last the body pops first, from 0.28 s for 0.28 s, so it is highest,
## 5 units up, at 0.42 s: the eye rides that high over its own layer (the fifth piece: 4 * 0.15 = 0.6).
func test_what_lies_on_a_piece_rides_exactly_as_high_as_it_hops() -> void:
	var puzzle := _puzzle("fish")
	var order: Array[int] = [0, 1, 2, 3, 4]
	var done := _placed_in(puzzle, order)
	var reveal := await _reveal(puzzle, done)
	reveal.pose(0.42)
	var body := _height(reveal, done, "body")
	var eye := _height(reveal, done, "eye")
	check(is_equal_approx(body, 5.0), "body at its peak: got %s, want 5" % body)
	check(is_equal_approx(eye, 5.6), "eye on the body: got %s, want 5.6" % eye)


## The top fin pops third, from 0.37 s, so it peaks at 0.51 s, at 0.3 + 5. The eye does not lie on it: the eye rides on
## the tail, 5 * sin(PI * 0.185 / 0.28) = 4.3761 up then (the body and its own pop are lower).
func test_a_hop_lifts_only_the_piece_and_what_lies_on_it() -> void:
	var puzzle := _puzzle("fish")
	var order: Array[int] = [0, 1, 2, 3, 4]
	var done := _placed_in(puzzle, order)
	var reveal := await _reveal(puzzle, done)
	reveal.pose(0.51)
	var fin := _height(reveal, done, "top fin")
	var eye := _height(reveal, done, "eye")
	check(absf(fin - 5.3) < 0.001, "top fin at its peak: got %s, want 5.3" % fin)
	check(absf(eye - 4.9761) < 0.001, "eye: got %s, want 0.6 + 4.3761" % eye)
