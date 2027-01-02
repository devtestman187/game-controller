## The speed round (Dec 23) changes how the cars are worked out, never where they are seen. The fixture holds, as they
## were at dae923339: every car, driver, wheel, key and ground of a driven race as parted on the big screen, their boxes
## on the screen, and the same cars in the race for one. make_same_cars.gd records them again after a change to the
## picture that is meant.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RecordedOptions := preload("res://tests/recorded_options.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const RaceWorld := preload("res://scripts/race/race_world.gd")
const OldSpread := preload("res://tests/old_spread.gd")
const NoHitLook := preload("res://tests/no_hit_look.gd")

const FIXTURE := "res://tests/fixtures/race_cars.json"
const STEP_S := 1.0 / 60.0
## Half a minute after a countdown of a few seconds: the bunched start and the first ramps.
const PICTURES := 35 * 60
const EVERY := 75
## A TV's size, and a phone's, where the screen's edges hold more cars in.
const SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(956, 440)]
## The fixture keeps four decimals: a thousandth of a unit, and a twentieth of a pixel, are not seen.
const CLOSE_UNITS := 0.001
const CLOSE_PX := 0.05


## For each screen and the race for one, the numbers of each recorded picture.
func stretches() -> Dictionary:
	var out := {}
	for size in SCREENS:
		var places := []
		var boxes := []
		out["party %d places" % size.x] = places
		out["party %d boxes" % size.x] = boxes
		var session := _race(4)
		var view := PartyView.new()
		await mount(view, size)
		# The fixture predates the early stop; test_race_party_settle bounds its difference at half a pixel.
		view._screen.spread = OldSpread.new()
		view.show_session(session)
		# The hit look is off: the fixture records where cars are seen without a hit (no_hit_look.gd).
		view._poses._hits = NoHitLook.new()
		for i in PICTURES:
			session.run_for(STEP_S)
			view.update(STEP_S)
			if i % EVERY == 0:
				places.append(_places(view))
				boxes.append(_boxes(view))
		unmount()
	out["lone places"] = await _lone()
	return out


func _lone() -> Array:
	var out := []
	var session := _race(1)
	var world := RaceWorld.new(1.0)
	await mount(world, SCREENS[0])
	for i in PICTURES:
		session.run_for(STEP_S)
		world.update(session, STEP_S)
		if i == 0:
			# The poses are built by the first picture; the countdown has no hit yet (no_hit_look.gd).
			world._poses._hits = NoHitLook.new()
		if i % EVERY != 0:
			continue
		var numbers := []
		for id: String in world.cars:
			_add(numbers, world.cars[id].transform)
			_add(numbers, world.shadows[id].transform)
		_add_multi(numbers, world.wheels.multimesh)
		_add_multi(numbers, (world.find_child("Keys", true, false) as MultiMeshInstance3D).multimesh)
		out.append(numbers)
	unmount()
	return out


static func _race(seats: int) -> RaceSession:
	var options := RecordedOptions.make()
	options.laps = 100
	var players: Array[RacePlayer] = []
	for i in seats:
		players.append(RacePlayer.new("p%d" % i if seats > 1 else RaceSession.PLAYER_ID, i))
	var session := RaceSession.new(options, 1, players)
	for player in players:
		session.set_away(player.id, true)
	return session


func _places(view: PartyView) -> Array:
	var out := []
	for id: String in view.cars:
		var body := view.cars[id]
		_add(out, body.transform)
		_add(out, (body.get_node("Driver") as Node3D).transform)
	for name: String in ["Wheels", "Keys"]:
		_add_multi(out, (view.find_child(name, true, false) as MultiMeshInstance3D).multimesh)
	# The grounds as drawn: the headless renderer keeps their buffer.
	for name: String in ["Shadows", "Discs"]:
		var ground := view.find_child(name, true, false) as MultiMeshInstance3D
		if ground != null:
			for value in ground.multimesh.buffer:
				out.append(snappedf(value, 0.0001))
	return out


func _boxes(view: PartyView) -> Array:
	var out := []
	for box in view.car_boxes:
		for value: float in [box.position.x, box.position.y, box.size.x, box.size.y]:
			out.append(snappedf(value, 0.001))
	return out


## The buffer, not the instances: the headless renderer keeps only what was written as a whole buffer.
static func _add_multi(out: Array, many: MultiMesh) -> void:
	for value in many.buffer:
		out.append(snappedf(value, 0.0001))


static func _add(out: Array, at: Transform3D) -> void:
	for row in 3:
		for value: float in [at.basis.x[row], at.basis.y[row], at.basis.z[row], at.origin[row]]:
			out.append(snappedf(value, 0.0001))


func test_the_cars_and_their_boxes_are_as_they_were() -> void:
	var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var got := await stretches()
	eq(got.size(), want.size(), "stretches")
	for stretch: String in want:
		var close := CLOSE_PX if stretch.ends_with("boxes") else CLOSE_UNITS
		var a: Array = got[stretch]
		var b: Array = want[stretch]
		eq(a.size(), b.size(), "%s: pictures" % stretch)
		var wrong := 0
		var worst := 0.0
		for i in mini(a.size(), b.size()):
			var mine: Array = a[i]
			var theirs: Array = b[i]
			wrong += absi(mine.size() - theirs.size())
			for k in mini(mine.size(), theirs.size()):
				var off := absf(mine[k] - theirs[k])
				worst = maxf(worst, off)
				wrong += 1 if off > close else 0
		eq(wrong, 0, "%s: numbers that moved (worst %.5f)" % [stretch, worst])
