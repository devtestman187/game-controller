## One player's round on one board, as today: the clock and its warning, the hint and the end. The caller gives the
## step time and the controls and reads the state; nothing here knows nodes or the real clock.
extends RefCounted

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const ShapeEvent := preload("res://scripts/shape/shape_event.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Frames := preload("res://scripts/shape/shape_frames.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")

enum Phase { PLAYING, FINISHED, TIME_UP }

var board: Board
var phase: Phase = Phase.PLAYING
## This round's whole clock.
var limit_s: float
var time_left_s: float
var elapsed_s: float = 0.0
## The time the picture took, or -1 while it is not complete.
var finish_time_s: float = -1.0
## The index of the target to light up for the piece in hand, or -1.
var hint_slot: int = -1
## The pieces that snapped in, by their index in the puzzle, first placed first.
var placed_order: Array[int] = []

## How long the piece in hand has been held.
var _held_s: float = 0.0


func _init(puzzle: Puzzle, rng: RandomNumberGenerator, frames: Frames = null, tuning: Tuning = null) -> void:
	board = Board.new(puzzle, rng, frames, tuning)
	limit_s = board.tuning.clock_s
	time_left_s = limit_s


func warning() -> bool:
	return time_left_s < Constants.WARNING_S


func step(dt_s: float, controls: Controls) -> Array[ShapeEvent]:
	var events: Array[ShapeEvent] = []
	if phase != Phase.PLAYING:
		return events
	var dt := clampf(dt_s, 0.0, Constants.MAX_STEP_S)
	elapsed_s += dt
	_count_down(dt, events)
	var held_before := board.held
	events.append_array(board.step(dt, controls))
	_note_placed(events)
	_update_hint(held_before, dt)
	_check_end(events)
	return events


func _count_down(dt: float, events: Array[ShapeEvent]) -> void:
	var before := time_left_s
	time_left_s = maxf(0.0, time_left_s - dt)
	if time_left_s > 0 and warning() and ceili(before) != ceili(time_left_s):
		events.append(ShapeEvent.new(ShapeEvent.Kind.TICK))


func _note_placed(events: Array[ShapeEvent]) -> void:
	for event in events:
		if event.kind == ShapeEvent.Kind.SNAP:
			placed_order.append(event.piece)


## The wait starts with the first step after the one that picked the piece up.
func _update_hint(held_before: int, dt: float) -> void:
	if board.held < 0 or board.held != held_before:
		_held_s = 0.0
		hint_slot = -1
		return
	_held_s += dt
	hint_slot = board.nearest_free_slot(board.held) if _held_s >= Constants.HINT_DELAY_S else -1


## A picture completed on the last step counts as finished.
func _check_end(events: Array[ShapeEvent]) -> void:
	if board.placed_count() == board.lies.size():
		phase = Phase.FINISHED
		finish_time_s = elapsed_s
		events.append(ShapeEvent.new(ShapeEvent.Kind.FINISHED))
	elif time_left_s <= 0:
		phase = Phase.TIME_UP
		board.put_down()
		hint_slot = -1
		events.append(ShapeEvent.new(ShapeEvent.Kind.TIME_UP))
