## Finds, for one round's seed, the biggest scale at which the big screen's boards (shape_big_layout.gd) hold every
## piece clear in their trays, and where the pieces lie (big.lies). It takes many tries, so a page runs it on a worker
## thread: start(), ask is_done() each picture, then take(); stop() ends it early. The same puzzle, screen and seed
## always give the same answer.
extends RefCounted

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Big := preload("res://scripts/shape/shape_big_layout.gd")
const Fit := preload("res://scripts/shape/shape_fit.gd")
const Deal := preload("res://scripts/shape/shape_deal.gd")
const Start := preload("res://scripts/shape/shape_start.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Try := preload("res://scripts/shape/shape_try.gd")
const Tray := preload("res://scripts/shape/rules/rules_tray.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")

## The orders the pieces are tried in: which fills a tray best depends on the shapes.
enum Largest { HEIGHT, WIDTH, AREA }

## Halvings of the range of scales: ends within 0.01 px per unit of the best.
const SEARCH_STEPS := 11
## A scale may take another drawing of the start angles than the first; more than these make no board bigger.
const DRAWINGS := 10

var _thread: Thread
## Written by stop() and only read by the search.
var _stopped := false
var _result: Big


## Starts the worker. One search for each of these objects, and whoever starts one takes or stops it.
func start(puzzle: Puzzle, view: Vector2, safe: Rect2, sides: int, number: int) -> void:
	_thread = Thread.new()
	_thread.start(func() -> void: _result = run(puzzle, view, safe, sides, number))


func is_done() -> bool:
	return _thread == null or not _thread.is_alive()


## The layout, once: null when stopped or when no scale fits the deal. Waits for a search still running.
func take() -> Big:
	_join()
	var out := _result
	_result = null
	return out


func stop() -> void:
	_stopped = true
	_join()
	_result = null


func _join() -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null


## The search itself, for a caller that can wait. Two boards have their trays below; one board may also have it
## beside, whichever draws bigger.
func run(puzzle: Puzzle, view: Vector2, safe: Rect2, sides: int, number: int) -> Big:
	var picture := Fit.picture_of(puzzle).grow(Fit.PICTURE_MARGIN)
	var drawings := _draw(puzzle, number)
	var out: Big = null
	for below: bool in ([true] if sides > 1 else [true, false]):
		var big := Big.new(view, safe, picture, sides)
		var high := minf(safe.size.x / sides / picture.size.x, safe.size.y / picture.size.y)
		var low := 0.0
		for step in SEARCH_STEPS:
			var middle := (low + high) / 2.0
			var lies := _lay(drawings, big.frames.tray_frame) if big.place(middle, below) else ([] as Array[Lie])
			if lies.is_empty():
				high = middle
			else:
				low = middle
		if low > 0.0 and (out == null or low > out.px_per_unit):
			big.place(low, below)
			big.lies = _lay(drawings, big.frames.tray_frame)
			out = big
	return null if _stopped else out


## The start angles of this seed's first drawings, as the game draws them.
static func _draw(puzzle: Puzzle, number: int) -> Start:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var out := Start.new(rng)
	# A tray of no size holds nothing, so every one of them is drawn.
	Deal.new(puzzle).best(out, Rect2(), DRAWINGS)
	return out


## The pieces placed in the tray at the first drawing and order that has room for all, or empty when none has or the
## search was stopped.
func _lay(drawings: Start, tray: Rect2) -> Array[Lie]:
	for drawing in drawings.tries:
		for first: int in Largest.size():
			if _stopped:
				return []
			var lies := _pack(drawing, tray, _ordered(drawing, first))
			if not lies.is_empty():
				return lies
	return []


## The pieces' numbers, the largest of this measure first; equals in the puzzle's order.
static func _ordered(drawing: Try, measure: Largest) -> Array[int]:
	var sizes := PackedFloat64Array()
	var order: Array[int] = []
	for i in drawing.pieces.size():
		var exact := drawing.pieces[i].exact
		sizes.append(exact[3] if measure == Largest.HEIGHT else exact[2] if measure == Largest.WIDTH
			else exact[2] * exact[3])
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return sizes[a] > sizes[b] if sizes[a] != sizes[b] else a < b)
	return order


## In this order, each piece as high and then as far left as it goes, a gap from the tray's sides and from each other.
## That fills the tray far better than the rows of Deal, so the boards can be bigger. Empty when one has no room.
static func _pack(drawing: Try, tray: Rect2, order: Array[int]) -> Array[Lie]:
	var room := tray.grow(Tray.TRAY_SLACK - Big.TRAY_GAP)
	var lies: Array[Lie] = []
	for i in order.size():
		lies.append(Lie.new())
	var taken: Array[Rect2] = []
	for layer in order.size():
		var i := order[layer]
		var box := drawing.pieces[i].box()
		var at := _free_corner(box.size, room, taken)
		if at == Vector2.INF:
			return []
		taken.append(Rect2(at, box.size))
		lies[i].angle_deg = drawing.pieces[i].angle_deg
		lies[i].pos = at - box.position
		lies[i].layer = layer
	return lies


## The highest, then leftmost, place for a box of this size among the corners that the tray and the taken boxes make,
## or Vector2.INF.
static func _free_corner(size: Vector2, room: Rect2, taken: Array[Rect2]) -> Vector2:
	var across: Array[float] = [room.position.x]
	var down: Array[float] = [room.position.y]
	for other in taken:
		across.append(other.end.x + Big.TRAY_GAP)
		down.append(other.end.y + Big.TRAY_GAP)
	across.sort()
	down.sort()
	for y in down:
		for x in across:
			var here := Rect2(Vector2(x, y), size)
			if room.encloses(here) and not _meets(here, taken):
				return here.position
	return Vector2.INF


## Whether a box comes closer than the gap to any of the others.
static func _meets(box: Rect2, others: Array[Rect2]) -> bool:
	var wide := box.grow(Big.TRAY_GAP - Tray.TRAY_SLACK)
	for other in others:
		if other.intersects(wide):
			return true
	return false
