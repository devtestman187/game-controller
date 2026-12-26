## The speed trial of the trophy street (--scene=houses): its parts, its street of prizes and its one SPEED-FINAL line
## a part. The pictures' times are fed in, so nothing here waits or is drawn.
extends "res://tests/case.gd"

const Trial := preload("res://scripts/house_trial/trial.gd")
const Street := preload("res://scripts/house_trial/trial_street.gd")
const Flags := preload("res://scripts/flags.gd")
const Paint := preload("res://scripts/house/house_paint.gd")


func test_the_streets_hold_every_prize_and_end_in_two_golden_floors() -> void:
	var seen: Dictionary[String, bool] = {}
	for i in 8:
		var floors := Street.floors_of(i, 8)
		eq(floors.size(), 8, "floors of house %d" % i)
		eq([floors[5].golden, floors[6].golden, floors[7].golden], [false, true, true], "golden in house %d" % i)
		eq(floors[7].puzzle, floors[6].puzzle, "the last game's prize twice, house %d" % i)
		for each in floors:
			seen["%s%d" % [each.puzzle, each.stars] if each.puzzle == "" else each.puzzle] = true
	# Rally with 1, 2 and 3 stars and the 18 statues.
	eq(seen.size(), 21, "kinds of prize: %s" % [seen.keys()])


## Each part is 2 s unmeasured and then 1 s here; 100 pictures of 10 ms fill a part, and a 25 ms one is late.
func test_it_prints_one_line_for_each_of_the_four_parts_and_ends() -> void:
	var trial := Trial.new()
	trial.flags = Flags.parse(["--scene=houses", "--seconds=1", "--moves=0",
		"--parts=4houses_still,4houses_glide,8houses_still,8houses_glide"])
	var ended := [0]
	trial.finished.connect(func() -> void: ended[0] += 1)
	# The scene's own clock stands still: only the times below pass.
	trial.process_mode = Node.PROCESS_MODE_DISABLED
	await mount(trial, Vector2i(1920, 1080))
	for part in 4:
		trial.advance(2000.0)
		for i in 99:
			trial.advance(10.0)
		eq(trial.lines.size(), part, "part %d not over after 990 ms" % part)
		trial.advance(25.0)
		eq(trial.lines.size(), part + 1, "part %d over" % part)
	eq(ended[0], 1, "ended once")
	var names := ["4houses_still", "4houses_glide", "8houses_still", "8houses_glide"]
	for i in trial.lines.size():
		var line := trial.lines[i]
		var want := "SPEED-FINAL scene=houses part=%s seconds=1.0 frames=100 avg_ms=10.15 p95_ms=10.00 max_ms=25.00 late=1 late100=1.0 " % names[i]
		check(line.begins_with(want), "line %d: %s" % [i, line])
		for field: String in [" triangles=", " draws=", " moves=0"]:
			check(line.contains(field), "%s in %s" % [field, line])


func test_the_moves_switch_is_on_unless_told() -> void:
	eq(Flags.parse([]).moves, true, "default")
	eq(Flags.parse(["--moves=0"]).moves, false, "off")
	var bad := Flags.parse(["--moves=2"])
	eq([bad.moves, bad.errors.size()], [true, 1], "a bad value")
	eq(Flags.parse(["--shots=pictures"]).shots, "pictures", "where pictures go")


func test_moves_0_holds_the_prizes_and_leaving_lets_them_go() -> void:
	for moves: bool in [false, true]:
		var trial := Trial.new()
		trial.flags = Flags.parse(["--moves=%d" % int(moves)])
		await mount(trial, Vector2i(640, 360))
		eq(Paint.is_still(), not moves, "held with --moves=%d" % int(moves))
		# By hand, not by waiting out two parts: the third part takes the street down and builds one of 8 houses.
		trial._next_part()
		trial._next_part()
		eq(Paint.is_still(), not moves, "still so on the next street")
		unmount()
		check(not Paint.is_still(), "free again after the trial")
