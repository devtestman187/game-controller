## Where "3, 2, 1", "Go!" and the place at the finish stand: never over the player's car as it is drawn; from above
## (Near, Far) not over the road just ahead of it either, inside the safe area, clear of the HUD's other parts and as
## large as ever. In Behind the middle of the screen is not free of the car either, so Behind is held to the same but
## for the road. The HUD is the one the race lays out, met by what it draws.
extends "res://tests/above_view_case.gd"

const CameraAbove := preload("res://scripts/race/race_camera_above.gd")
const RaceMap := preload("res://scripts/race/race_map.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")

const TILTS: Array[float] = [40.0, 50.0, 80.0]
const SPEEDS: Array[float] = [1.0, 2.0, 5.0]
## The count's font is this share of the safe height (the brief: not smaller than before this change).
const COUNT_SHARE := 0.2
## "The road just ahead": the 2.5 tiles the camera's own rule keeps on the screen, over the road's whole width.
const AHEAD_TILES := 2.5
const AHEAD_PIECES := 5
const STEP_S := 1.0 / 60.0
## Pictures judged: every 6th while the count stands, every 3rd while "Go!" lets the car move.
const COUNT_EVERY := 6
const GO_EVERY := 3
## The one case that does not hold: on the 4:3 tablet no place on the screen stays free of the car for the whole of
## "Go!" at this size, as the car drives across it (Near at every speed, Far from car speed 2). "3, 2, 1" keep clear.
## Listed by name, so that a change for better or worse shows.
const GO_NEAR_MISS := "go NEAR 1024x768: over the car"
const GO_FAR_MISS := "go FAR 1024x768: over the car"
## "Go!" and the finish place stay 1 s and 2 s; a little more shows that they have left.
const FINISH_PICTURES := 126


## One picture's judge: the world, a HUD for each screen and what was found broken.
class Run:
	var world: RaceWorld
	var session: RaceSession
	var huds: Array[Hud] = []
	var faults: Dictionary[String, int] = {}
	var seen_texts: Dictionary[String, bool] = {}


func _safe(i: int) -> Rect2:
	var notch := NOTCHES[i]
	return Rect2(notch.x, notch.y, SCREENS[i].x - notch.x - notch.z, SCREENS[i].y - notch.y - notch.w)


func _new_run(speed: float) -> Run:
	var options := Options.new()
	options.car_speed = speed
	options.laps = 1
	var run := Run.new()
	run.session = RaceSession.new(options, 1)
	# The computer drives the player's car, so that it reaches the finish.
	run.session.set_away(RaceSession.PLAYER_ID, true)
	run.world = RaceWorld.new()
	await mount(run.world, SCREENS[0])
	for i in SCREENS.size():
		var hud := Hud.new()
		await mount(hud, SCREENS[i])
		hud.lay_out(_safe(i))
		run.huds.append(hud)
	_step(run, 0.0)
	return run


func _step(run: Run, delta_s: float) -> void:
	if delta_s > 0.0:
		run.session.advance(delta_s, Steer.Kind.NONE)
	run.world.update(run.session, delta_s)
	for hud in run.huds:
		hud.refresh(run.session, Steer.Kind.NONE, delta_s)


# The road from the car to AHEAD_TILES past it, in pieces, as this screen sees it.
func _road_ahead(run: Run, size: Vector2) -> Array[PackedVector2Array]:
	var track := run.session.sim.track
	var car := run.session.blend.to_of(RaceSession.PLAYER_ID, run.session.sim).distance
	var half := track.road_width * 0.5
	var out: Array[PackedVector2Array] = []
	for i in AHEAD_PIECES:
		var quad := PackedVector2Array()
		for corner: Vector2 in [Vector2(0, -1), Vector2(1, -1), Vector2(1, 1), Vector2(0, 1)]:
			var at: RallyVec = track.point_beside(car + (i + corner.x) * AHEAD_TILES / AHEAD_PIECES, corner.y * half)
			quad.append(_on_screen(run.world.camera, RaceMap.to_world(track, at.x, at.y), size))
		out.append(quad)
	return out


func _meets_box(shape: PackedVector2Array, box: Rect2) -> bool:
	var square := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end,
		Vector2(box.position.x, box.end.y)])
	return not Geometry2D.intersect_polygons(shape, square).is_empty()


# What of the HUD's other parts shows now, by name.
func _others(hud: Hud) -> Screen:
	var screen := Screen.new()
	var parts: Dictionary[String, Control] = {"place": hud.place_chip, "lap": hud.lap_chip,
		"bolts": hud.bolts_chip, "last call": hud.call_chip, "map": hud.map}
	for name: String in parts:
		if parts[name].visible:
			_cover(screen, name, parts[name].get_global_rect())
	_cover(screen, "back", hud.back_rect())
	if hud.arrows.visible:
		_cover(screen, "left arrow", hud.arrows.arrow_rect(Steer.Kind.LEFT))
		_cover(screen, "right arrow", hud.arrows.arrow_rect(Steer.Kind.RIGHT))
	return screen


# What the count breaks on screen i in this picture; `road_too` also keeps the road ahead free.
func _broken(run: Run, i: int, car: Array[PackedVector2Array], road_too: bool) -> Array[String]:
	var hud := run.huds[i]
	var size := Vector2(SCREENS[i])
	var box := hud.count_chip.get_global_rect()
	var out: Array[String] = []
	var place := Outline.to_pixels(size)
	for outline in car:
		if _meets_box(place * outline, box):
			out.append("over the car")
			break
	if road_too:
		for quad in _road_ahead(run, size):
			if _meets_box(quad, box):
				out.append("over the road ahead")
				break
	if not _safe(i).grow(0.5).encloses(box):
		out.append("outside the safe area")
	var others := _others(hud)
	for name: String in others.shapes:
		if _meets_box(others.shapes[name], box):
			out.append("over the " + name)
	var label := hud.count_chip.label
	if label.get_theme_font_size("font_size") != roundi(_safe(i).size.y * COUNT_SHARE):
		out.append("font %d" % label.get_theme_font_size("font_size"))
	if not box.grow(0.5).encloses(label.get_global_rect()) or label.size.x < label.get_minimum_size().x:
		out.append("text clipped")
	return out


# Judges this picture in every view and tilt on every screen. The view changes under a running HUD, as a saved setting
# changed behind a panel would.
func _judge_count(run: Run, phase: String) -> void:
	var views: Array[CameraAbove.View] = [CameraAbove.View.NEAR, CameraAbove.View.FAR, CameraAbove.View.BEHIND]
	for view in views:
		var above := view != CameraAbove.View.BEHIND
		for tilt: float in (TILTS if above else [50.0] as Array[float]):
			run.world.set_camera_view(view, tilt)
			var car := Outline.seen(run.world.camera, _outline.parts(run.world))
			for i in run.huds.size():
				var hud := run.huds[i]
				if not hud.count_chip.visible:
					continue
				hud.refresh(run.session, Steer.Kind.NONE, 0.0)
				run.seen_texts[hud.count_chip.label.text] = true
				var broken := _broken(run, i, car, above and phase == "count")
				var at := "go" if phase == "count" and run.session.countdown_left_s() <= 0.0 else phase
				for fault in broken:
					var key := "%s %s %dx%d: %s" % [at, CameraAbove.View.find_key(view), SCREENS[i].x, SCREENS[i].y,
						fault]
					run.faults[key] = int(run.faults.get(key, 0)) + 1


# The count and "Go!" from the grid until "Go!" has left.
func _run_count(run: Run) -> void:
	var n := 0
	var go_s := 0.0
	while go_s < 1.0:
		if n % (GO_EVERY if go_s > 0.0 else COUNT_EVERY) == 0:
			_judge_count(run, "count")
		_step(run, STEP_S)
		if run.session.countdown_left_s() <= 0.0:
			go_s += STEP_S
		n += 1


# On to the player's finish, then the place for as long as it shows. Only the rules run until then.
func _run_finish(run: Run) -> void:
	while not run.session.player_finished() and not run.session.race_over():
		run.session.run_for(RaceSession.MAX_CATCH_UP_S)
	check(run.session.player_finished(), "the player's car never finished")
	_step(run, STEP_S)
	for n in FINISH_PICTURES:
		if n % COUNT_EVERY == 0:
			_judge_count(run, "finish")
		_step(run, STEP_S)


func _count_faults_at(speed: float, known: Array) -> void:
	var run := await _new_run(speed)
	_run_count(run)
	for text: String in ["3", "2", "1", "Go!"]:
		check(run.seen_texts.has(text), "%s was never judged" % text)
	_run_finish(run)
	check(run.seen_texts.size() == 5, "the finish place was never judged: %s" % [run.seen_texts.keys()])
	eq(run.faults.keys(), known, "faults at speed %s" % speed)


func test_the_count_and_the_place_keep_clear_at_car_speed_1() -> void:
	await _count_faults_at(1.0, [GO_NEAR_MISS])


func test_the_count_and_the_place_keep_clear_at_car_speed_2() -> void:
	await _count_faults_at(2.0, [GO_NEAR_MISS, GO_FAR_MISS])


func test_the_count_and_the_place_keep_clear_at_car_speed_5() -> void:
	await _count_faults_at(5.0, [GO_NEAR_MISS, GO_FAR_MISS])


# The last call is at its widest with two digits, and the finish place at its widest with "2nd!".
func test_the_finish_place_and_the_widest_last_call_never_cover_each_other() -> void:
	for i in SCREENS.size():
		var options := Options.new()
		options.laps = 10
		var race := FakeRace.new(options, 1)
		race.order = ["cpu1", "you", "cpu2", "cpu3"]
		race.last_call_s = 10.0
		race.sim.cars[RaceSession.PLAYER_ID].finished = true
		var hud := Hud.new()
		await mount(hud, SCREENS[i])
		hud.lay_out(_safe(i))
		hud.refresh(race, Steer.Kind.NONE, 0.0)
		var said := hud.count_chip.label.text
		eq(said, "2nd!", "the place at %s" % SCREENS[i])
		var count := hud.count_chip.get_global_rect()
		var last := hud.call_chip.get_global_rect()
		check(hud.call_chip.visible and not count.intersects(last),
			"%s: place %s on last call %s" % [SCREENS[i], count, last])
		unmount()
