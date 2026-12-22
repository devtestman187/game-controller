## One round: the clock, its warning, the hint and the end. Steps are 1/16 s, which adds up exactly, so 120 s are
## 1920 steps and today's 10 s hint delay is 160. Positions are field units; a target at [20, 20] lies at (36, 33).
extends "res://tests/case.gd"

const Round := preload("res://scripts/shape/shape_round.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const ShapeEvent := preload("res://scripts/shape/shape_event.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const STEP_S := 0.0625
const ROUND_STEPS := 1920
const SQUARE := '{"rect": [10, 10]}'


func _round(shapes: Array[String]) -> Round:
	var list := PackedStringArray()
	for i in shapes.size():
		var x := 20 + 30 * i
		list.append('{"id": "p%d", "shape": %s, "color": "red", "at": [%d, 20]}' % [i, shapes[i], x])
	var loader := Loader.new()
	var puzzle := loader.parse('{"id": "t", "name": "t", "level": "easy", "pieces": [%s]}' % ", ".join(list), "t")
	eq(loader.error, "", "test puzzle")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return Round.new(puzzle, rng)


func _controls(move := Vector2.ZERO, grab := false) -> Controls:
	var controls := Controls.new()
	controls.move = move
	controls.grab = grab
	return controls


## Steps with nothing pressed; all the events.
func _idle(game: Round, steps: int) -> Array[ShapeEvent]:
	var events: Array[ShapeEvent] = []
	for i in steps:
		events.append_array(game.step(STEP_S, _controls()))
	return events


func _press(game: Round) -> Array[ShapeEvent]:
	return game.step(STEP_S, _controls(Vector2.ZERO, true))


## Lays piece [i] at [at] and takes it: one step with the button down, one with it up.
func _take(game: Round, i: int, at: Vector2) -> void:
	game.board.lies[i].state = Lie.State.LOOSE
	game.board.lies[i].pos = at
	game.board.lies[i].angle_deg = 0.0
	game.board.pointer = at
	_press(game)
	_idle(game, 1)
	eq(game.board.held, i, "picked up for the case")


func _kinds(events: Array[ShapeEvent]) -> Array[int]:
	var kinds: Array[int] = []
	for event in events:
		kinds.append(event.kind)
	return kinds


func test_a_round_starts_with_two_minutes_and_nothing_decided() -> void:
	var game := _round([SQUARE])
	eq(game.phase, Round.Phase.PLAYING, "phase")
	eq(game.time_left_s, 120.0, "time left")
	eq(game.warning(), false, "warning")
	eq(game.hint_slot, -1, "hint")
	eq(game.finish_time_s, -1.0, "finish time")


func test_the_clock_counts_the_step_time_and_a_long_step_as_a_tenth() -> void:
	var game := _round([SQUARE])
	_idle(game, 16)
	eq(game.time_left_s, 119.0, "after a second")
	eq(game.elapsed_s, 1.0, "elapsed")
	game.step(5.0, _controls())
	eq(game.elapsed_s, 1.1, "a stall")
	game.step(-1.0, _controls())
	eq(game.elapsed_s, 1.1, "no step back")


func test_the_warning_starts_below_15_seconds() -> void:
	var game := _round([SQUARE])
	# 105 s are 1680 steps.
	_idle(game, 1680)
	eq([game.time_left_s, game.warning()], [15.0, false], "at 15 s")
	_idle(game, 1)
	eq(game.warning(), true, "below 15 s")


func test_each_new_second_of_the_warning_ticks_once() -> void:
	var game := _round([SQUARE])
	var seconds: Array[int] = []
	for i in ROUND_STEPS - 1:
		for event in game.step(STEP_S, _controls()):
			eq(event.kind, ShapeEvent.Kind.TICK, "only ticks before the end")
			seconds.append(ceili(game.time_left_s))
	# The shown second changes on leaving 15 s only once 14 is reached.
	eq(seconds, [14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1] as Array[int], "seconds ticked")


func test_after_120_seconds_time_is_up() -> void:
	var game := _round([SQUARE])
	_idle(game, ROUND_STEPS - 1)
	eq(game.phase, Round.Phase.PLAYING, "a step before")
	eq(_kinds(_idle(game, 1)), [ShapeEvent.Kind.TIME_UP] as Array[int], "events")
	eq([game.phase, game.time_left_s, game.finish_time_s], [Round.Phase.TIME_UP, 0.0, -1.0], "ended")


func test_at_time_up_the_piece_in_hand_is_put_down_loose() -> void:
	var game := _round([SQUARE])
	_take(game, 0, Vector2(60, 50))
	_idle(game, ROUND_STEPS)
	eq(game.board.held, -1, "nothing in hand")
	eq(game.board.lies[0].state, Lie.State.LOOSE, "state")
	eq(game.board.lies[0].layer, 1, "on top of the dealt layer 0")


func test_nothing_moves_after_time_up() -> void:
	var game := _round([SQUARE])
	_idle(game, ROUND_STEPS)
	game.board.lies[0].pos = Vector2(8, 49)
	var events := game.step(STEP_S, _controls(Vector2(1, 0), true))
	eq(events.size(), 0, "no events")
	eq(game.board.pointer, Vector2(8, 49), "pointer")
	eq(game.board.held, -1, "no pickup")
	eq(game.elapsed_s, 120.0, "clock stopped")


func test_the_last_piece_finishes_the_picture_with_the_time_taken() -> void:
	var game := _round([SQUARE, '{"circle": 5}'])
	_take(game, 0, Vector2(60, 50))
	game.board.lies[0].pos = Vector2(36, 33)
	eq(_kinds(_press(game)), [ShapeEvent.Kind.SNAP] as Array[int], "one of two placed")
	eq(game.phase, Round.Phase.PLAYING, "still playing")
	_idle(game, 1)
	_take(game, 1, Vector2(60, 50))
	game.board.lies[1].pos = Vector2(66, 33)
	eq(_kinds(_press(game)), [ShapeEvent.Kind.SNAP, ShapeEvent.Kind.FINISHED] as Array[int], "events")
	eq(game.phase, Round.Phase.FINISHED, "phase")
	# 7 steps: take 2, drop 1, release 1, take 2, drop 1.
	eq(game.finish_time_s, 0.4375, "time taken")
	_idle(game, 16)
	eq([game.elapsed_s, game.time_left_s], [0.4375, 119.5625], "clock stopped")
	var before: Vector2 = game.board.pointer
	game.step(STEP_S, _controls(Vector2(1, 0)))
	eq(game.board.pointer, before, "nothing moves")


## Targets at x 36 and 66: piece 1 goes to the wrong place first, then both snap, the second one first.
func test_the_round_keeps_the_order_the_pieces_were_placed() -> void:
	var game := _round([SQUARE, '{"circle": 5}'])
	_take(game, 1, Vector2(60, 50))
	_press(game)
	_idle(game, 1)
	eq(game.placed_order, [] as Array[int], "a wrong drop is not placed")
	_take(game, 1, Vector2(60, 50))
	game.board.lies[1].pos = Vector2(66, 33)
	_press(game)
	_idle(game, 1)
	_take(game, 0, Vector2(60, 50))
	game.board.lies[0].pos = Vector2(36, 33)
	_press(game)
	eq(game.placed_order, [1, 0] as Array[int], "as placed")


func test_a_drop_on_the_last_step_finishes_instead_of_time_up() -> void:
	var game := _round([SQUARE])
	_take(game, 0, Vector2(60, 50))
	_idle(game, ROUND_STEPS - 3)
	game.board.lies[0].pos = Vector2(36, 33)
	eq(_kinds(_press(game)), [ShapeEvent.Kind.SNAP, ShapeEvent.Kind.FINISHED] as Array[int], "events")
	eq([game.phase, game.finish_time_s], [Round.Phase.FINISHED, 120.0], "finished")


func test_the_hint_comes_after_10_seconds_in_hand() -> void:
	var game := _round([SQUARE])
	_take(game, 0, Vector2(60, 50))
	# Taking it used one counted step: the one with the button up.
	_idle(game, 158)
	eq(game.hint_slot, -1, "one step short")
	_idle(game, 1)
	eq(game.hint_slot, 0, "after 10 s")


func test_the_hint_is_the_nearest_free_target_the_piece_fits() -> void:
	# Targets at x 36 (square), 66 (square) and 96 (circle).
	var game := _round([SQUARE, SQUARE, '{"circle": 5}'])
	_take(game, 0, Vector2(92, 33))
	game.board.lies[0].angle_deg = 40.0
	_idle(game, 160)
	eq(game.hint_slot, 1, "not the circle's nearer target, and the angle does not matter")
	game.board.lies[0].pos = Vector2(30, 33)
	_idle(game, 1)
	eq(game.hint_slot, 0, "follows the piece")
	game.board.lies[1].slot = 0
	_idle(game, 1)
	eq(game.hint_slot, 1, "a taken target is not shown")


func test_putting_the_piece_down_ends_the_hint_and_its_wait() -> void:
	var game := _round([SQUARE])
	_take(game, 0, Vector2(60, 50))
	_idle(game, 170)
	_press(game)
	eq(game.hint_slot, -1, "gone with the drop")
	_idle(game, 1)
	_take(game, 0, Vector2(60, 50))
	_idle(game, 158)
	eq(game.hint_slot, -1, "waits again")
	_idle(game, 1)
	eq(game.hint_slot, 0, "after another 10 s")


func test_with_empty_hands_there_is_no_hint() -> void:
	var game := _round([SQUARE])
	_idle(game, 200)
	eq(game.hint_slot, -1, "hint")
