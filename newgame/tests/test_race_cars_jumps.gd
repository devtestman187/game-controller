## The cars round a ramp, picture by picture: the approach, the jump and the landing, as they were drawn at 73d96f26d.
## test_race_cars_same.gd looks only every 75th picture, which steps over most of a jump. make_cars_jumps.gd records
## the fixture again after a change to the picture that is meant.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RecordedOptions := preload("res://tests/recorded_options.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const OldSpread := preload("res://tests/old_spread.gd")
const NoHitLook := preload("res://tests/no_hit_look.gd")

const FIXTURE := "res://tests/fixtures/race_cars_jumps.json"
const STEP_S := 1.0 / 60.0
const PICTURES := 35 * 60
## Every second picture near a ramp: a jump lasts many more.
const EVERY := 2
## A car is near a ramp from this far before its lip to this far past it, in tiles.
const BEFORE_TILES := 2.0
const PAST_TILES := 1.5
const CLOSE_UNITS := 0.001


## For each recorded car and picture: which, then its body's and its ground's twelve numbers each.
func stretch() -> Dictionary:
	var numbers := []
	var airborne := 0
	var session := _race()
	var view := PartyView.new()
	await mount(view, Vector2i(1920, 1080))
	# The fixture predates the early stop; test_race_party_settle bounds its difference at half a pixel.
	view._screen.spread = OldSpread.new()
	view.show_session(session)
	# The hit look is off: the fixture records where cars are seen without a hit (no_hit_look.gd).
	view._poses._hits = NoHitLook.new()
	for i in PICTURES:
		session.run_for(STEP_S)
		view.update(STEP_S)
		if i % EVERY != 0:
			continue
		var at := 0
		for id: String in view.cars:
			at += 1
			var car := session.sim.cars[id]
			if not (car.airborne() or _near(session, Vector2(car.x, car.y))):
				continue
			airborne += 1 if car.airborne() else 0
			numbers.append(i * 10 + at)
			_add(numbers, view.cars[id].transform)
			_add(numbers, view._grounds.place_of(id))
	unmount()
	return {"airborne": airborne, "numbers": numbers}


static func _near(session: RaceSession, at: Vector2) -> bool:
	var track := session.sim.track
	var progress := track.nearest_progress(at.x, at.y)
	for ramp in track.ramps:
		var to_lip := fposmod(ramp.lip_progress - progress + PAST_TILES, track.length())
		if to_lip <= PAST_TILES + BEFORE_TILES:
			return true
	return false


static func _race() -> RaceSession:
	var options := RecordedOptions.make()
	options.laps = 100
	var players: Array[RacePlayer] = []
	for i in RaceSession.MAX_PLAYERS:
		players.append(RacePlayer.new("p%d" % i, i))
	var session := RaceSession.new(options, 1, players)
	for player in players:
		session.set_away(player.id, true)
	return session


static func _add(out: Array, at: Transform3D) -> void:
	for row in 3:
		for value: float in [at.basis.x[row], at.basis.y[row], at.basis.z[row], at.origin[row]]:
			out.append(snappedf(value, 0.0001))


func test_cars_round_a_ramp_are_drawn_as_they_were() -> void:
	var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var got := await stretch()
	eq(got["airborne"], int(want["airborne"]), "car pictures in the air")
	var a: Array = got["numbers"]
	var b: Array = want["numbers"]
	eq(a.size(), b.size(), "numbers recorded")
	var wrong := 0
	var worst := 0.0
	for i in mini(a.size(), b.size()):
		var off := absf(a[i] - b[i])
		worst = maxf(worst, off)
		wrong += 1 if off > CLOSE_UNITS else 0
	eq(wrong, 0, "numbers that moved (worst %.5f)" % worst)
