## A match of teams: one board, or two with the same tray from the same seed, under one clock. A player is a number
## from 0 in seat order, and each side's hands are its players in that order. No hand reaches the other board. Like
## the boards it knows no nodes and no real clock.
extends RefCounted

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const Twins := preload("res://scripts/shape/shape_twins.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const ShapeEvent := preload("res://scripts/shape/shape_event.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Frames := preload("res://scripts/shape/shape_frames.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")

enum Phase { PLAYING, OVER }
## AWAY: a whole side stayed away too long.
enum Why { NONE, FULL_BOARD, TIME_UP, AWAY }
## The winner of a draw, and of one board that was not finished.
const NOBODY := -1

## By side: one or two.
var boards: Array[Board] = []
var phase: Phase = Phase.PLAYING
var why: Why = Why.NONE
## The side that won, or NOBODY. One board alone has side 0 win when it is finished.
var winner: int = NOBODY
var limit_s: float
var time_left_s: float
var elapsed_s: float = 0.0
## The time the winning board took, or -1 while none is complete.
var finish_time_s: float = -1.0
## For each event of the last step, the side it happened on, or -1 for the clock.
var event_sides := PackedInt32Array()

## By player: the side, and the hand's place on that side's board.
var _side_of: PackedInt32Array
var _seat_of := PackedInt32Array()
## By side: how long the whole side has been away.
var _away_s := PackedFloat64Array()


## "side_of" gives each player's side, 0 or 1; all 0 is everybody together on one board. The clock is the tuning's.
func _init(puzzle: Puzzle, seed_value: int, side_of: PackedInt32Array, tuning: Tuning = null,
		frames: Frames = null) -> void:
	var values := Tuning.new() if tuning == null else tuning
	_side_of = side_of
	limit_s = values.clock_s
	time_left_s = limit_s
	var players: Array[int] = []
	players.resize(2 if side_of.has(1) else 1)
	players.fill(0)
	for side in side_of:
		_seat_of.append(players[side])
		players[side] += 1
	var twins := Twins.new(puzzle)
	for count in players:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var board := Board.new(puzzle, rng, frames, values, twins)
		board.seat_hands(count)
		boards.append(board)
		_away_s.append(0.0)


## Every board gets this tray, as the search for the big screen's scale laid it; before the first step.
func lay(places: Array[Lie]) -> void:
	for board in boards:
		board.lay(places)


## One step with the controls of every player, in player order. While a whole side is away the match waits: only that
## side's time away is counted.
func step(dt_s: float, controls: Array[Controls]) -> Array[ShapeEvent]:
	var events: Array[ShapeEvent] = []
	event_sides.clear()
	if phase != Phase.PLAYING:
		return events
	var dt := clampf(dt_s, 0.0, Constants.MAX_STEP_S)
	if waiting():
		_count_away(dt)
		return events
	elapsed_s += dt
	_count_down(dt, events)
	for side in boards.size():
		var of_side: Array[Controls] = []
		for player in _side_of.size():
			if _side_of[player] == side:
				of_side.append(controls[player])
		for event in boards[side].step_hands(dt, of_side):
			_add(events, event, side)
	_check_end(events)
	return events


func board_of(player: int) -> Board:
	return boards[_side_of[player]]


## What the player's hand holds and does, for its character.
func hand_of(player: int) -> Hand:
	return board_of(player).hands[_seat_of[player]]


## The player's piece is put down where it is.
func leave(player: int) -> void:
	board_of(player).leave(_seat_of[player])


## A side that comes back stops the count of its time away.
func come_back(player: int) -> void:
	board_of(player).come_back(_seat_of[player])
	if not _side_away(_side_of[player]):
		_away_s[_side_of[player]] = 0.0


## Whether the match stands still for a side that is wholly away.
func waiting() -> bool:
	return phase == Phase.PLAYING and range(boards.size()).any(_side_away)


func drawn() -> bool:
	return phase == Phase.OVER and boards.size() == 2 and winner == NOBODY


func _side_away(side: int) -> bool:
	return boards[side].hands.all(func(hand: Hand) -> bool: return hand.away)


## The match ends for the other side; when both reach the limit in one step, for neither.
func _count_away(dt: float) -> void:
	var gone: Array[int] = []
	for side in boards.size():
		if _side_away(side):
			_away_s[side] += dt
		if _away_s[side] >= Constants.AWAY_LIMIT_S:
			gone.append(side)
	if gone.is_empty():
		return
	if boards.size() == 2 and gone.size() == 1:
		winner = 1 - gone[0]
	_end(Why.AWAY)


func _count_down(dt: float, events: Array[ShapeEvent]) -> void:
	var before := time_left_s
	time_left_s = maxf(0.0, time_left_s - dt)
	if Round.ticks(before, time_left_s):
		_add(events, ShapeEvent.new(ShapeEvent.Kind.TICK), -1)


## A board completed on the last step counts as finished. At time up the board with more pieces wins.
func _check_end(events: Array[ShapeEvent]) -> void:
	var full: Array[int] = []
	for side in boards.size():
		if boards[side].placed_count() == boards[side].lies.size():
			full.append(side)
	if not full.is_empty():
		winner = full[0] if full.size() == 1 else NOBODY
		finish_time_s = elapsed_s
		for side in full:
			_add(events, ShapeEvent.new(ShapeEvent.Kind.FINISHED), side)
		_end(Why.FULL_BOARD)
	elif time_left_s <= 0:
		if boards.size() == 2 and boards[0].placed_count() != boards[1].placed_count():
			winner = 0 if boards[0].placed_count() > boards[1].placed_count() else 1
		_add(events, ShapeEvent.new(ShapeEvent.Kind.TIME_UP), -1)
		_end(Why.TIME_UP)


func _end(reason: Why) -> void:
	phase = Phase.OVER
	why = reason
	for board in boards:
		board.put_down()


func _add(events: Array[ShapeEvent], event: ShapeEvent, side: int) -> void:
	events.append(event)
	event_sides.append(side)
