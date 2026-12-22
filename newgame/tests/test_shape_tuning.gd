## The values the sliders set: today's defaults, what is saved, what a round does with them and what they must not
## touch. Expected values are written out from the plan and today's numbers, never read back from the code.
extends "res://tests/case.gd"

const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Scene := preload("res://scripts/shape/shape_scene.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const NEAR := 0.001
const DT := 0.0625
const CHECKER := "res://scripts/shape/rules/checker.gd"
## One square, side 10, its target at [20, 20] of the board, so at (36, 33) of the field.
const SQUARE := ('{"id": "t", "name": "t", "level": "easy", "pieces": '
	+ '[{"id": "p", "shape": {"rect": [10, 10]}, "color": "red", "at": [20, 20]}]}')


## Collects what is printed, to read the line a puzzle's start writes.
class Printed extends Logger:
	var lines: PackedStringArray = []

	func _log_message(message: String, _error: bool) -> void:
		lines.append(message.strip_edges())


func _near(got: float, want: float, what: String) -> void:
	check(absf(got - want) < NEAR, "%s: got %s, want %s" % [what, got, want])


func _values(tuning: Tuning, want: Array[float], what: String) -> void:
	_near(tuning.stick_speed_per_s, want[0], what + " stick speed")
	_near(tuning.grab_range, want[1], what + " grab range")
	_near(tuning.fit_distance, want[2], what + " distance to fit")
	_near(tuning.fit_angle_deg, want[3], what + " angle to fit")
	_near(tuning.clock_s, want[4], what + " clock")


func _puzzle() -> Puzzle:
	return Loader.new().parse(SQUARE, "t")


func _board(tuning: Tuning) -> Board:
	return Board.new(_puzzle(), RandomNumberGenerator.new(), null, tuning)


func _controls(move := Vector2.ZERO, grab := false) -> Controls:
	var controls := Controls.new()
	controls.move = move
	controls.grab = grab
	return controls


func _tap(board: Board) -> void:
	board.step(0.1, _controls(Vector2.ZERO, true))
	board.step(0.1, _controls())


## The square in hand is let go "off" field units right of its target, turned by "angle".
func _snaps(tuning: Tuning, off: float, angle: float) -> bool:
	var board := _board(tuning)
	board.lies[0].pos = Vector2(60, 40)
	board.lies[0].angle_deg = 0.0
	board.pointer = Vector2(60, 40)
	_tap(board)
	board.lies[0].pos = Vector2(36 + off, 33)
	board.lies[0].angle_deg = angle
	_tap(board)
	return board.lies[0].state == Lie.State.LOCKED


func test_the_defaults_are_todays_values() -> void:
	# Today: pointer 48 units a second, reach times 1, a quarter of the diameter, 15 degrees, 120 s.
	_values(Tuning.new(), [48.0, 1.0, 0.25, 15.0, 120.0], "new")
	_values(Tuning.from_text(""), [48.0, 1.0, 0.25, 15.0, 120.0], "no file")


func test_saved_values_come_back() -> void:
	var one := Tuning.new()
	one.stick_speed_per_s = 72.0
	one.grab_range = 1.5
	one.fit_distance = 0.4
	one.fit_angle_deg = 30.0
	one.clock_s = 300.0
	_values(Tuning.from_text(one.to_text()), [72.0, 1.5, 0.4, 30.0, 300.0], "read back")


func test_a_broken_file_gives_the_defaults() -> void:
	for text: String in ["{", "nonsense", "[1, 2]", "7", '{"clock_s": "long", "grab_range": null}']:
		_values(Tuning.from_text(text), [48.0, 1.0, 0.25, 15.0, 120.0], "file %s" % text)


func test_a_value_past_an_end_is_held_at_the_end() -> void:
	var high := '{"stick_speed_per_s": 1000, "grab_range": 9, "fit_distance": 3, "fit_angle_deg": 90, "clock_s": 1e9}'
	_values(Tuning.from_text(high), [96.0, 2.5, 0.5, 45.0, 600.0], "too high")
	var low := '{"stick_speed_per_s": 0, "grab_range": -1, "fit_distance": 0, "fit_angle_deg": 0, "clock_s": 1}'
	_values(Tuning.from_text(low), [24.0, 0.5, 0.1, 5.0, 30.0], "too low")


func test_the_stick_speed_moves_the_pointer() -> void:
	var tuning := Tuning.new()
	tuning.stick_speed_per_s = 96.0
	var board := _board(tuning)
	board.pointer = Vector2(40, 40)
	board.step(0.1, _controls(Vector2.RIGHT))
	# 96 a second for a tenth of a second.
	_near(board.pointer.x, 49.6, "pointer x")


func test_the_grab_range_reaches_further() -> void:
	# The square's edge is 5 units from the pointer. Today's reach is 2.6 * 1.3 = 3.38, twice that is 6.76.
	for reach: Array in [[1.0, false], [2.0, true]]:
		var tuning := Tuning.new()
		tuning.grab_range = reach[0]
		var board := _board(tuning)
		board.lies[0].pos = Vector2(60, 40)
		board.lies[0].angle_deg = 0.0
		board.pointer = Vector2(50, 40)
		_tap(board)
		eq(board.held == 0, reach[1], "held with range %s" % reach[0])


func test_the_distance_to_fit_sets_how_near_a_drop_snaps() -> void:
	# The square's diameter is 14.14: a quarter is 3.54, half is 7.07. The drop is 5 off.
	var tuning := Tuning.new()
	check(not _snaps(tuning, 5.0, 0.0), "5 off snaps at a quarter")
	tuning.fit_distance = 0.5
	check(_snaps(tuning, 5.0, 0.0), "5 off does not snap at a half")


func test_the_angle_to_fit_sets_how_turned_a_drop_may_be() -> void:
	var tuning := Tuning.new()
	check(not _snaps(tuning, 0.0, 25.0), "25 degrees snaps at 15")
	tuning.fit_angle_deg = 30.0
	check(_snaps(tuning, 0.0, 25.0), "25 degrees does not snap at 30")


func test_the_clock_runs_for_the_set_seconds() -> void:
	var tuning := Tuning.new()
	tuning.clock_s = 30.0
	var game := Round.new(_puzzle(), RandomNumberGenerator.new(), null, tuning)
	_near(game.time_left_s, 30.0, "at the start")
	# 299 steps of a tenth leave a tenth; the 301st is surely past the end.
	for i in 299:
		game.step(0.1, _controls())
	eq(game.phase, Round.Phase.PLAYING, "after 29.9 s")
	for i in 2:
		game.step(0.1, _controls())
	eq(game.phase, Round.Phase.TIME_UP, "after 30.1 s")


func _scene(file: FakeFile) -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.tuning_file = file
	await mount(scene, Vector2i(844, 390))
	scene.set_process(false)
	return scene


func test_a_round_takes_the_saved_values_and_a_change_waits_for_the_next() -> void:
	var scene := await _scene(FakeFile.new('{"clock_s": 300}'))
	scene.start(_puzzle())
	_near(scene.game.time_left_s, 300.0, "saved clock")
	scene.tuning.clock_s = 60.0
	scene.tuning.stick_speed_per_s = 96.0
	scene.game.board.pointer = Vector2(40, 40)
	scene.game.step(0.1, _controls(Vector2.RIGHT))
	# Still today's 48: 4.8 units.
	_near(scene.game.board.pointer.x, 44.8, "running round's speed")
	scene.start(_puzzle())
	_near(scene.game.time_left_s, 60.0, "next round's clock")


func test_the_end_card_after_time_up_shows_the_set_clock() -> void:
	var scene := await _scene(FakeFile.new('{"clock_s": 600}'))
	scene.start(_puzzle())
	scene.game.time_left_s = DT
	scene._process(DT)
	eq(scene.ending.time.text, "10:00", "time shown")


func test_a_puzzle_start_writes_the_values_used_to_the_log() -> void:
	var scene := await _scene(FakeFile.new('{"clock_s": 300, "grab_range": 1.5}'))
	var printed := Printed.new()
	OS.add_logger(printed)
	scene.start(_puzzle())
	OS.remove_logger(printed)
	var want := ("SHAPE-START puzzle=t stick_speed_per_s=48 grab_range=1.5 fit_distance=0.25"
		+ " fit_angle_deg=15 clock_s=300 stick_size=1 floating_stick=true")
	check(printed.lines.has(want), "log: got %s, want %s" % [printed.lines, want])


## Every script the checker loads, however far down.
func _loaded_by(path: String, seen: Array[String]) -> Array[String]:
	seen.append(path)
	var finder := RegEx.create_from_string('"(res://scripts/[^"]+\\.gd)"')
	for found in finder.search_all(FileAccess.get_file_as_string(path)):
		if not seen.has(found.get_string(1)):
			_loaded_by(found.get_string(1), seen)
	return seen


func test_the_puzzle_checker_keeps_the_fixed_limits() -> void:
	var loaded := _loaded_by(CHECKER, [])
	check(loaded.size() > 10, "scripts found: %d" % loaded.size())
	for path in loaded:
		var text := FileAccess.get_file_as_string(path)
		check(not path.contains("shape_tuning") and not text.contains("shape_tuning"), path + " reads the sliders")
