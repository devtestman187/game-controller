## The speed round (Dec 23) works out less for a driver who shows nothing new, never anything else. The fixture holds,
## as they were at 95dfcd4db, a driven race in which every driver goes through the reactions in turn: each driver's
## pose, tip and dip, what the reaction says, and the arrows, puffs and knock stars round them. The winner's stars are
## not in it: test_race_party_win_stars.gd holds them. make_same_poses.gd records it again after a change that is meant.
extends "res://tests/case.gd"

const PartyView := preload("res://scripts/race/race_party_view.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const Effects := preload("res://scripts/race/race_effects.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const Cars := preload("res://tests/test_race_cars_same.gd")
const OldSpread := preload("res://tests/old_spread.gd")
const NoHitLook := preload("res://tests/no_hit_look.gd")

const FIXTURE := "res://tests/fixtures/race_poses.json"
const STEP_S := 1.0 / 60.0
const SIZE := Vector2i(1920, 1080)
## Twenty seconds of driving after the countdown.
const PICTURES := 20 * 60
const EVERY := 11
## Each driver is given the next reaction of the round after this many pictures, one driver a step behind the other.
const TURN_OF := 50
const ROUND: Array[DriverState.Kind] = [DriverState.Kind.PLAIN, DriverState.Kind.GAIN, DriverState.Kind.BUMP,
	DriverState.Kind.BUMPED, DriverState.Kind.WIN, DriverState.Kind.PLAIN, DriverState.Kind.PLAIN]
## The fixture keeps four decimals.
const CLOSE := 0.001


## The numbers of each recorded picture.
func stretch() -> Array:
	var session := Cars._race(4)
	var view := PartyView.new()
	await mount(view, SIZE)
	# The fixture predates the early stop; test_race_party_settle bounds its difference at half a pixel.
	view._screen.spread = OldSpread.new()
	view.show_session(session)
	# The hit look is off: the fixture records where cars are seen without a hit (no_hit_look.gd).
	view._poses._hits = NoHitLook.new()
	while session.countdown_left_s() > 0.0:
		session.run_for(STEP_S)
		view.update(STEP_S)
	var out := []
	for i in PICTURES:
		_give(view, i)
		session.run_for(STEP_S)
		view.update(STEP_S)
		if i % EVERY == 0:
			out.append(_numbers(view))
	unmount()
	return out


func _give(view: PartyView, i: int) -> void:
	var car := 0
	for id: String in view.cars:
		if (i + car * TURN_OF / 4) % TURN_OF == 0:
			var state: DriverState = view._poses.of(id)
			state.kind = ROUND[((i + car * TURN_OF / 4) / TURN_OF + car) % ROUND.size()]
			state.since_s = 0.0
		car += 1


func _numbers(view: PartyView) -> Array:
	var out := []
	# A winner's stars are out a moment longer than the win itself, as they shrink away.
	var winning := false
	for car in view.cars.size():
		var level := view._effects._levels[car * Effects.Shape.size() + Effects.Shape.WIN_STARS]
		winning = winning or level > 0.0
	for id: String in view.cars:
		var driver := view.cars[id].get_node("Driver") as MeshInstance3D
		var state: DriverState = view._poses.of(id)
		Cars._add(out, driver.transform)
		out.append_array([state.kind, state.side, snappedf(state.turn, 0.0001), snappedf(state.since_s, 0.0001)])
		var worn := -1
		for pose in Poses.POSES.size():
			var kind := Poses.POSES[pose].x as DriverState.Kind
			if driver.mesh == view._poses.mesh_of(id, kind, Poses.POSES[pose].y):
				worn = pose
		out.append(worn)
	var effects := view._effects
	var draws: Array[MultiMeshInstance3D] = [effects.arrows, effects.puffs]
	if not winning:
		draws.append(effects.stars)
	for draw in draws:
		var count := draw.multimesh.visible_instance_count
		out.append(count)
		if count > 0:
			for value in draw.multimesh.buffer.slice(0, count * 12):
				out.append(snappedf(value, 0.0001))
	return out


func test_the_poses_and_the_effects_are_as_they_were() -> void:
	var want: Array = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var got := await stretch()
	eq(got.size(), want.size(), "pictures")
	var wrong := 0
	var worst := 0.0
	for i in mini(got.size(), want.size()):
		var mine: Array = got[i]
		var theirs: Array = want[i]
		wrong += absi(mine.size() - theirs.size())
		for k in mini(mine.size(), theirs.size()):
			var off := absf(mine[k] - theirs[k])
			worst = maxf(worst, off)
			wrong += 1 if off > CLOSE else 0
	eq(wrong, 0, "numbers that moved (worst %.5f)" % worst)
