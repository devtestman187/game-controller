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
var hint_slot: int:
	get:
		return board.hands[0].hint_slot
	set(value):
		board.hands[0].hint_slot = value
## The pieces that snapped in, by their index in the puzzle, first placed first.
var placed_order: Array[int]:
	get:
		return board.placed_order


func _init(puzzle: Puzzle, rng: RandomNumberGenerator, frames: Frames = null, tuning: Tuning = null) -> void:
	board = Board.new(puzzle, rng, frames, tuning)
	limit_s = board.tuning.clock_s
	time_left_s = limit_s


func warning() -> bool:
	return time_left_s < Constants.WARNING_S


## Whether the clock, going from "before" to "after", has reached a new second of the warning time.
static func ticks(before: float, after: float) -> bool:
	return after > 0 and after < Constants.WARNING_S and ceili(before) != ceili(after)


func step(dt_s: float, controls: Controls) -> Array[ShapeEvent]:
	var events: Array[ShapeEvent] = []
	if phase != Phase.PLAYING:
		return events
	var dt := clampf(dt_s, 0.0, Constants.MAX_STEP_S)
	elapsed_s += dt
	_count_down(dt, events)
	events.append_array(board.step(dt, controls))
	_check_end(events)
	return events


func _count_down(dt: float, events: Array[ShapeEvent]) -> void:
	var before := time_left_s
	time_left_s = maxf(0.0, time_left_s - dt)
	if ticks(before, time_left_s):
		events.append(ShapeEvent.new(ShapeEvent.Kind.TICK))


## A picture completed on the last step counts as finished.
func _check_end(events: Array[ShapeEvent]) -> void:
	if board.placed_count() == board.lies.size():
		phase = Phase.FINISHED
		finish_time_s = elapsed_s
		events.append(ShapeEvent.new(ShapeEvent.Kind.FINISHED))
	elif time_left_s <= 0:
		phase = Phase.TIME_UP
		board.put_down()
		events.append(ShapeEvent.new(ShapeEvent.Kind.TIME_UP))
