## A recording of one player's round as it was before several hands came to the board: the same seed and input give
## the same end. The literals were taken from the rules as they stood then; this file goes with the next change to how
## a round alone plays.
extends "res://tests/case.gd"

const Round := preload("res://scripts/shape/shape_round.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const STEP_S := 0.0625
const PUZZLE := '{"id": "t", "name": "t", "level": "medium", "pieces": [' \
	+ '{"id": "a", "shape": {"rect": [14, 8]}, "color": "red", "at": [20, 20], "rotated": true},' \
	+ '{"id": "b", "shape": {"rect": [14, 8]}, "color": "blue", "at": [50, 20], "rotated": true},' \
	+ '{"id": "c", "shape": {"circle": 6}, "color": "red", "at": [20, 50]},' \
	+ '{"id": "d", "shape": {"rect": [18, 18]}, "color": "blue", "at": [55, 50], "rotated": true}]}'

var _trace := PackedStringArray()


func _round() -> Round:
	var loader := Loader.new()
	var puzzle := loader.parse(PUZZLE, "t")
	eq(loader.error, "", "test puzzle")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return Round.new(puzzle, rng)


func _step(game: Round, move: Vector2, grab: bool, turn: int = 0, stick: float = 0.0) -> void:
	var controls := Controls.new()
	controls.move = move
	controls.grab = grab
	controls.turn_buttons = turn
	controls.turn_stick = stick
	var hint := game.hint_slot
	for event in game.step(STEP_S, controls):
		if event.kind != 3:
			_trace.append("%d:%d" % [event.kind, event.piece])
	if game.hint_slot != hint:
		_trace.append("h%d" % game.hint_slot)


## Random pushing, turning and pressing from a seeded generator, the same every time.
func _fidget(game: Round, steps: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var move := Vector2.ZERO
	for i in steps:
		if i % 12 == 0:
			move = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		_step(game, move, rng.randi() % 9 == 0, rng.randi_range(-1, 1), rng.randf_range(-1, 1))


func _steer(game: Round, to: Vector2) -> void:
	for i in 80:
		var away := to - game.board.pointer
		if away.length() < 0.5:
			return
		_step(game, away / 3.0, false)


## Takes piece [i], turns it for [turns] steps and drops it with its middle at [at].
func _carry(game: Round, i: int, turns: int, at: Vector2) -> void:
	_steer(game, game.board.lies[i].pos)
	_step(game, Vector2.ZERO, true)
	_step(game, Vector2.ZERO, false)
	for n in turns:
		_step(game, Vector2.ZERO, false, 1)
	var held := game.board.held
	if held >= 0:
		_steer(game, game.board.pointer + at - game.board.lies[held].pos)
	_step(game, Vector2.ZERO, true)
	_step(game, Vector2.ZERO, false)


func _end(game: Round) -> String:
	var parts := PackedStringArray()
	for lie in game.board.lies:
		parts.append("%.3f,%.3f,%.3f,%d,%d,%d" % [lie.pos.x, lie.pos.y, lie.angle_deg, lie.state, lie.slot, lie.layer])
	parts.append("p %.3f,%.3f held %d phase %d left %.4f done %.4f order %s hint %d" % [game.board.pointer.x,
		game.board.pointer.y, game.board.held, game.phase, game.time_left_s, game.finish_time_s, game.placed_order,
		game.hint_slot])
	return "|".join(parts)


func test_fidgeting_then_carrying_ends_as_recorded() -> void:
	var game := _round()
	_fidget(game, 400)
	for i in 4:
		var lie := game.board.lies[i]
		if lie.state != Lie.State.LOCKED:
			var target := game.board.target_at(i)
			_carry(game, i, int(fposmod(game.board.puzzle.pieces[i].target_angle_deg - lie.angle_deg, 360.0)
				/ 11.25), target)
	_steer(game, game.board.lies[3].pos)
	_step(game, Vector2.ZERO, true)
	for n in 200:
		_step(game, Vector2.ZERO, false)
	eq(_end(game), "36.000,33.000,360.000,4,0,4|66.000,33.000,360.000,4,1,5|36.000,63.000,0.000,4,2,6|"
		+ "71.000,63.000,0.000,4,3,7|p 71.000,63.000 held -1 phase 1 left 78.0000 done 42.0000 order [0, 1, 2, 3] hint -1",
		"end")
	eq(" ".join(_trace), "0:0 1:0 0:1 1:1 0:2 1:2 0:3 1:3 5:-1", "events")


func test_holding_a_piece_to_time_up_ends_as_recorded() -> void:
	var game := _round()
	_steer(game, game.board.lies[2].pos)
	_step(game, Vector2.ZERO, true)
	for n in 2000:
		_step(game, Vector2(1, -0.3) if n < 20 else Vector2.ZERO, false)
	eq(_end(game), "137.333,22.865,72.945,0,-1,1|108.921,49.938,277.876,0,-1,2|154.000,31.215,0.000,2,-1,4|"
		+ "116.728,27.728,315.000,0,-1,0|p 154.000,31.215 held -1 phase 2 left 0.0000 done -1.0000 order [] hint -1",
		"end")
	eq(" ".join(_trace), "0:2 h2 4:-1 h-1", "events")
