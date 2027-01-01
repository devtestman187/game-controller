## The pushing apart of the drawn cars stops as soon as no car would move by more than a quarter of a pixel at
## 1920x1080: fewer rounds, the same picture to the eye, and no trembling. "The same to the eye" is: never a whole
## pixel from the old picture, and over half a pixel in at most 2 pictures of 100.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const ScreenRoom := preload("res://scripts/race/race_screen_room.gd")
const Spread := preload("res://scripts/race/race_spread.gd")
const OldSpread := preload("res://tests/old_spread.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const FULL := Vector2i(1920, 1080)
## The quarter pixel of the rule, and what a drawn car may differ from the old picture: never WHOLE_PX, and over
## HALF_PX in at most MOST_OVER_PERCENT of the pictures.
const STILL_PX := 0.25
const HALF_PX := 0.5
const WHOLE_PX := 1.0
const MOST_OVER_PERCENT := 2
## Of seeds 1 to 8 the ones that differ the most from the old pictures (3, 4 and 7), before and with the starting grid:
## up to 0.881 px once, and up to 18 pictures of 1278 over half a pixel.
const SEEDS: Array[int] = [3, 4, 7]
## More pictures than a race of one lap takes (two minutes).
const MOST_PICTURES := 7200
## Pictures enough for bunched cars to have settled, and pictures watched after that.
const SETTLE := 120
const WATCHED := 60
## The distance along the track between the spots where standing cars are tried.
const SPOT_STEP := 3.0


# A race of one lap with the computer at all four wheels.
func _race(race_seed: int) -> RaceSession:
	var players: Array[RacePlayer] = []
	for color in 4:
		players.append(RacePlayer.new("s%d" % color, color))
	var options := Options.new()
	options.laps = 1
	var session := RaceSession.new(options, race_seed, players)
	for player in players:
		session.set_away(player.id, true)
	return session


func _view(session: RaceSession, old: bool) -> View:
	var view := View.new()
	await mount(view, FULL)
	if old:
		view._screen.spread = OldSpread.new()
	view.show_session(session)
	return view


func _put_all(session: RaceSession, progress: float) -> void:
	var p := session.sim.track.point_beside(progress, 0.0)
	var t := session.sim.track.tangent_at(progress)
	for car: RallyCar in session.sim.cars.values():
		car.x = p.x
		car.y = p.y
		car.heading = atan2(t.y, t.x)


func _seen(view: View, id: String) -> Vector2:
	return view.camera.unproject_position(view.cars[id].position)


# The largest distance between a car's place in the two pictures, in pixels.
func _differ(now: View, was: View) -> float:
	var most := 0.0
	for id: String in now.cars:
		most = maxf(most, _seen(now, id).distance_to(_seen(was, id)))
	return most


func test_no_picture_of_whole_races_is_a_pixel_from_the_old_one_and_few_are_half_a_pixel() -> void:
	for race_seed in SEEDS:
		var sessions: Array[RaceSession] = [_race(race_seed), _race(race_seed)]
		var now := await _view(sessions[0], false)
		var was := await _view(sessions[1], true)
		var most := _differ(now, was)
		var bunched := 0
		var over := 0
		var pictures := 0
		while not sessions[0].race_over() and pictures < MOST_PICTURES:
			pictures += 1
			for session in sessions:
				session.run_for(RaceSession.STEP_S)
			now.update()
			was.update()
			var apart := _differ(now, was)
			most = maxf(most, apart)
			over += 1 if apart > HALF_PX else 0
			bunched += 0 if now._screen.spread.rests(now._screen.heads, now._screen.rooms) else 1
		check(sessions[0].race_over(), "seed %d: the race is over after %d pictures" % [race_seed, pictures])
		check(bunched > 100, "seed %d: cars were bunched in %d pictures, want over 100" % [race_seed, bunched])
		check(most < WHOLE_PX, "seed %d: a car is %.3f px from its old place, want under %.2f" % [race_seed, most,
			WHOLE_PX])
		check(over * 100 <= pictures * MOST_OVER_PERCENT, "seed %d: over %.1f px in %d of %d pictures, want at most %d%%"
			% [race_seed, HALF_PX, over, pictures, MOST_OVER_PERCENT])
		print("seed %d: %d pictures, %d bunched, at most %.3f px from the old places, over %.1f in %d" % [race_seed,
			pictures, bunched, most, HALF_PX, over])
		unmount()


func test_a_settling_pack_takes_fewer_rounds_than_before() -> void:
	var sessions: Array[RaceSession] = [_race(1), _race(1)]
	var views: Array[View] = [await _view(sessions[0], false), await _view(sessions[1], true)]
	var rounds: Array[int] = [0, 0]
	for session in sessions:
		_put_all(session, 9.0)
	for picture in SETTLE:
		for i in 2:
			views[i].update()
			rounds[i] += views[i]._screen.spread.rounds_run
	check(rounds[0] < rounds[1], "rounds over %d pictures: got %d, want under the old %d" % [SETTLE, rounds[0],
		rounds[1]])
	print("rounds: %d now, %d before" % rounds)


# A quarter pixel in head widths is checked by drawing: a step that long across the screen, at the nearest head.
func test_the_pushing_is_told_what_a_quarter_pixel_is_at_full_size() -> void:
	var session := _race(1)
	var view := await _view(session, false)
	_put_all(session, 9.0)
	view.update()
	var width := ScreenRoom.HEAD_UNITS * View.CAR_SCALE * View.DRIVER_SCALE
	var most_px := 0.0
	for id: String in view.cars:
		var head := view.cars[id].transform * (view.cars[id].get_node("Driver") as Node3D).transform \
			* ScreenRoom.HEAD_MIDDLE
		var side := head + view.camera.basis.x * width
		most_px = maxf(most_px, view.camera.unproject_position(head).distance_to(
			view.camera.unproject_position(side)))
	var told_px := view._screen.spread.still_widths * most_px
	check(absf(told_px - STILL_PX) < 0.01, "a step of %.4f px ends the pushing, want %.2f" % [told_px, STILL_PX])


func test_standing_cars_do_not_tremble_in_a_pack_or_at_an_edge() -> void:
	var session := _race(1)
	var view := await _view(session, false)
	var held := 0
	var most := 0.0
	var at_worst := 0.0
	var spot := 0.0
	while spot < session.sim.track.length():
		_put_all(session, spot)
		for picture in SETTLE:
			view.update()
		for id: String in view.cars:
			var room := view._screen.rooms[id].size
			if room.x < 2.0 * Spread.MOST - 0.001 or room.y < 2.0 * Spread.MOST - 0.001:
				held += 1
		var before: Dictionary[String, Vector2] = {}
		for id: String in view.cars:
			before[id] = _seen(view, id)
		for picture in WATCHED:
			view.update()
			for id: String in view.cars:
				var now := _seen(view, id)
				if now.distance_to(before[id]) > most:
					most = now.distance_to(before[id])
					at_worst = spot
				before[id] = now
		spot += SPOT_STEP
	check(held > 0, "no spot had a car held at an edge of the screen")
	check(most <= STILL_PX, "a standing car moved %.3f px between two pictures at %.0f" % [most, at_worst])
	print("standing cars moved at most %.4f px, %d times held at an edge" % [most, held])
