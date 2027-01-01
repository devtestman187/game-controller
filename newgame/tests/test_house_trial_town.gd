## The speed trial's parts that show the party's own town (--scene=houses): the moment after a game, the golden floors
## before the last one, the end of a party and the building of a town. The pictures' times are fed in, so nothing here
## waits or is drawn.
extends "res://tests/case.gd"

const Trial := preload("res://scripts/house_trial/trial.gd")
const Parts := preload("res://scripts/house_trial/trial_parts.gd")
const Flags := preload("res://scripts/flags.gd")
const Paint := preload("res://scripts/house/house_paint.gd")
const HouseCrown := preload("res://scripts/house/house_crown.gd")
const Crown := preload("res://scripts/town/town_crown.gd")
const HouseGoal := preload("res://scripts/house/house_goal.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")

const ALL: Array[String] = ["4houses_still", "4houses_glide", "8houses_still", "8houses_glide", "build-4", "moment-4",
	"last-4", "end-4", "end-8"]
## More pictures than any part takes here.
const PICTURES_MOST := 2000


func _trial(args: Array[String]) -> Trial:
	var trial := Trial.new()
	var all: Array[String] = ["--scene=houses"]
	all.append_array(args)
	trial.flags = Flags.parse(PackedStringArray(all))
	# The scene's own clock stands still: only the times fed below pass.
	trial.process_mode = Node.PROCESS_MODE_DISABLED
	await mount(trial, Vector2i(1920, 1080))
	return trial


## One picture of `ms`. True when a step of the town was built in it.
func _picture(trial: Trial, ms: float) -> bool:
	trial.advance(ms)
	if trial.stage == null or not trial.stage.view.ahead.is_processing():
		return false
	# The town's one step a picture does not run by itself under a disabled node, so it is run as a picture would.
	trial.stage.view.ahead._process(0.0)
	return true


## A town part with its town built and its settling over: the next picture is the part's first measured one.
func _stood(part: String) -> Trial:
	var trial := await _trial(["--parts=" + part] as Array[String])
	for i in PICTURES_MOST:
		if trial.stage == null or trial.stage.stands:
			break
		_picture(trial, 10.0)
	check(trial.stage != null and trial.stage.stands, "%s: the town stands" % part)
	return trial


func _part_of(line: String) -> String:
	return line.get_slice("part=", 1).get_slice(" ", 0)


func _run_all(trial: Trial) -> Array[String]:
	var ended := [false]
	trial.finished.connect(func() -> void: ended[0] = true)
	var parts_over := 0
	for i in PICTURES_MOST:
		if ended[0]:
			break
		_picture(trial, 100.0)
		# A frame passes between two parts, as on a screen: what one part threw away is then gone.
		if trial.lines.size() > parts_over:
			parts_over = trial.lines.size()
			await tree.process_frame
	var out: Array[String] = []
	for line in trial.lines:
		out.append(_part_of(line))
	return out


## build-4 comes before the other towns: theirs would leave it meshes already made.
func test_without_the_parts_flag_all_nine_parts_run_in_order() -> void:
	var trial := await _trial(["--seconds=1", "--moves=0"] as Array[String])
	eq(await _run_all(trial), ALL, "parts")
	for line in trial.lines:
		for field: String in [" p95_ms=", " late=", " max_ms=", " triangles=", " draws=", " gpu_ms=", " cpu_ms=",
				" size=", " renderer="]:
			check(line.contains(field), "%s in %s" % [field, line])


func test_the_parts_flag_runs_the_named_parts_in_the_trials_order() -> void:
	var trial := await _trial(["--seconds=1", "--parts=end-4,4houses_still"] as Array[String])
	eq(await _run_all(trial), ["4houses_still", "end-4"] as Array[String], "parts")


func test_names_that_are_no_parts_are_left_out_and_none_left_means_all() -> void:
	eq(Parts.chosen(PackedStringArray()), ALL, "no flag")
	eq(Parts.chosen(PackedStringArray(["last-4", "nothing"])), ["last-4"] as Array[String], "one unknown")
	eq(Parts.chosen(PackedStringArray(["nothing"])), ALL, "only unknown")


## The sixth picture that built a step takes 30 ms, the others 10.
func test_build_4_counts_one_picture_a_step_and_its_longest() -> void:
	var trial := await _trial(["--parts=build-4"] as Array[String])
	var steps := 0
	var built := false
	for i in PICTURES_MOST:
		if not trial.lines.is_empty():
			break
		built = _picture(trial, 30.0 if built and steps == 6 else 10.0)
		steps += int(built)
	check(steps > 6, "a town is many steps: %d" % steps)
	eq(trial.lines.size(), 1, "one line")
	if trial.lines.size() == 1:
		var line := trial.lines[0]
		check(line.contains(" frames=%d " % steps), "%d pictures: %s" % [steps, line])
		check(line.contains(" max_ms=30.00 "), "longest: %s" % line)


func test_moment_4_has_one_winner_whose_floor_lands() -> void:
	var trial := await _stood("moment-4")
	if trial.stage == null:
		return
	var lots := trial.stage.lots
	eq(lots.size(), 4, "players")
	eq(lots.map(func(lot: ViewLot) -> int: return Entry.floors(lot.entries).size()), [6, 6, 6, 6], "games")
	eq(lots.filter(func(lot: ViewLot) -> bool: return lot.entries[-1].stars == 3).size(), 1, "winners")
	var newest := trial.stage.view.house_of(1).get_node("Newest") as Node3D
	var rest := newest.position
	_picture(trial, 2000.0)
	_picture(trial, 1000.0)
	eq(newest.visible, false, "not there after 1 s")
	_picture(trial, 3000.0)
	eq(newest.visible, true, "there after 4 s")
	check(newest.position.is_equal_approx(rest), "landed: %s, want %s" % [newest.position, rest])
	eq(trial.stage.view.ahead.is_processing(), false, "nothing built while measured")


## 0.4 s wait, then two floors rise: after 3 s both stand and the toys are two pale floors up.
func test_last_4_raises_the_golden_floors_under_the_toys() -> void:
	var trial := await _stood("last-4")
	if trial.stage == null:
		return
	_picture(trial, 2000.0)
	var toy := trial.stage.view.toy_of(0)
	var rest := toy.position.y
	_picture(trial, 3000.0)
	check(is_equal_approx(toy.position.y - rest, 2.0 * HouseGoal.HIGH), "lifted by %f" % (toy.position.y - rest))
	var pale := trial.stage.view.pale_of(0)
	check(pale != null and pale.visible, "the golden floors are seen")


func _end_shows(part: String, players: int) -> void:
	var trial := await _stood(part)
	if trial.stage == null:
		return
	var lots := trial.stage.lots
	eq(lots.size(), players, "players")
	eq(lots.map(func(lot: ViewLot) -> int: return Entry.floors(lot.entries).size()).count(7), players, "8 games counted each, the last floor two of them")
	eq(lots.filter(func(lot: ViewLot) -> bool: return lot.champion).size(), 1, "one winner")
	var view := trial.stage.view
	var toy := view.toy_of(1)
	var head := (toy.get_parent() as Node3D).position + toy.position + Vector3(0, HouseCrown.HEAD_HIGH, 0)
	var crown := view.get_node("Built/Surroundings/Crown") as Node3D
	_picture(trial, 2000.0)
	_picture(trial, 100.0)
	check(crown.position.y > head.y + 1.0, "still over the toy at 0.1 s: %s" % crown.position)
	# The crown sits at 1.8 s; the first burst opens 0.6 s later.
	_picture(trial, 2500.0)
	# The crown's node is over its foot, by the foot's depth at the size it has.
	var foot := crown.position + Vector3(0, Crown.FOOT * HouseCrown.SCALE * crown.scale.y, 0)
	check(crown.visible and foot.distance_to(head) < 0.01, "sits: %s, want %s" % [foot, head])
	var fireworks := view.find_child("Fireworks", true, false) as Node3D
	var up := 0 if fireworks == null else fireworks.get_children().filter(func(burst: Node) -> bool:
		return (burst as Node3D).visible).size()
	check(fireworks != null and fireworks.visible and up > 0, "bursts shown: %d" % up)


func test_end_4_sits_the_crown_and_shows_fireworks() -> void:
	await _end_shows("end-4", 4)


func test_end_8_sits_the_crown_and_shows_fireworks() -> void:
	await _end_shows("end-8", 8)


func test_leaving_in_the_moment_lets_the_prizes_go() -> void:
	var trial := await _stood("moment-4")
	if trial.stage == null:
		return
	_picture(trial, 2000.0)
	_picture(trial, 1000.0)
	eq(Paint.is_still(), true, "held by the moment")
	unmount()
	eq(Paint.is_still(), false, "free after leaving")
