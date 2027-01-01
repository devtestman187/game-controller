## Where the count stands: "3", "2", "1" and "Go!" in the middle of the whole screen, their ink and not only their box,
## large and inside the safe area, in the race for one and on the party's screen. The place at the player's finish
## stays in its column: never over their car as it is drawn, inside the safe area, clear of the HUD's other parts.
extends "res://tests/above_view_case.gd"

const CameraAbove := preload("res://scripts/race/race_camera_above.gd")
const PartyHud := preload("res://scripts/race/race_party_hud.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Readability := preload("res://tests/readability.gd")
const Ink := preload("res://tests/count_ink.gd")

## Screen and safe area: phones with their notches (956x440 with 62 pt at both sides), two tablets and a TV.
const SHOWN: Array = [
	[Vector2i(844, 390), Rect2(47, 0, 750, 369)],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(2560, 1600), Rect2(0, 0, 2560, 1600)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
const TRACKS: Array[String] = ["loop_a", "loop_b"]
## A digit's ink is about a third of the screen's height; 3 percent of that for the pixels' smoothing.
const DIGIT_HIGH := 1.0 / 3.0
const DIGIT_SLACK := 0.03
## "Go!" is as large as a digit, its capital G as high as one: within a few hundredths, as a G dips past the line. Its
## card, as high as a digit's, takes at most half the screen's width.
const GO_SLACK := 0.05
const GO_CARD_MOST := 0.5
## The ink's middle is this close to the screen's, in px.
const CENTER_SLACK_PX := 2.0
const TILTS: Array[float] = [45.0, 50.0, 80.0]
const SPEEDS: Array[float] = [1.0, 2.0, 5.0]
## The finish place's font is this share of the safe height; on a screen narrower than 16:9 it is also at most this
## share of the safe width, so that the column at the left edge stays narrow.
const PLACE_SHARE := 0.2
const PLACE_WIDE_SHARE := 0.11
const WIDE_ASPECT := 16.0 / 9.0
const STEP_S := 1.0 / 60.0
const EVERY := 6
## The finish place stays 2 s; a little more shows that it has left.
const FINISH_PICTURES := 126


## One picture's judge: the world, a HUD for each screen and what was found broken.
class Run:
	var world: RaceWorld
	var session: RaceSession
	var huds: Array[Hud] = []
	var faults: Dictionary[String, int] = {}
	var seen_texts: Dictionary[String, bool] = {}


# `players` seats on the party's screen; none names the race for one, with its own player.
func _race(track: String, players: int) -> FakeRace:
	var options := Options.new()
	options.track_id = track
	options.laps = 10
	var seats: Array[RacePlayer] = []
	for seat in players:
		seats.append(RacePlayer.new("s%d" % seat, seat))
	var race := FakeRace.new(options, 1) if players == 0 else FakeRace.new(options, 1, seats)
	if players > 0:
		race.order = RaceSession.new(options, 1, seats).places()
	race.countdown_s = 3.0
	return race


# What is wrong with the count as it stands now; `others` are the HUD's other parts that show.
func _count_faults(chip: Control, label: Label, shown: Array, others: Array[Rect2]) -> Array[String]:
	var size: Vector2i = shown[0]
	var screen := Vector2(size)
	var safe: Rect2 = shown[1]
	var faults: Array[String] = []
	var ink := Ink.box(label)
	var card := chip.get_global_rect()
	if ink.get_center().distance_to(screen / 2.0) > CENTER_SLACK_PX:
		faults.append("ink's middle %s, the screen's %s" % [ink.get_center(), screen / 2.0])
	if card.get_center().distance_to(screen / 2.0) > CENTER_SLACK_PX:
		faults.append("card's middle %s, the screen's %s" % [card.get_center(), screen / 2.0])
	if not safe.grow(0.5).encloses(card) or not card.grow(0.5).encloses(ink):
		faults.append("card %s: outside safe %s or ink %s outside it" % [card, safe, ink])
	var slack := GO_SLACK if label.text == "Go!" else DIGIT_SLACK
	if absf(ink.size.y / (screen.y * DIGIT_HIGH) - 1.0) > slack:
		faults.append("%s ink %.0f px high, want %.0f" % [label.text, ink.size.y, screen.y * DIGIT_HIGH])
	if label.text == "Go!" and card.size.x > screen.x * GO_CARD_MOST + 0.5:
		faults.append("Go! card %.0f of %.0f wide" % [card.size.x, screen.x])
	var read: Dictionary = Readability.check(chip, screen)
	for fault: String in read.faults:
		faults.append(fault)
	if read.seen != 1:
		faults.append("%d texts in the card" % read.seen)
	for other in others:
		if card.intersects(other):
			faults.append("card %s lies on the HUD part %s" % [card, other])
	return faults


# The HUD's other parts that show, as boxes.
func _boxes(parts: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for part: Control in parts:
		if part.is_visible_in_tree():
			out.append(part.get_global_rect())
	return out


func _alone_parts(hud: Hud) -> Array[Rect2]:
	var out := _boxes([hud.place_chip, hud.lap_chip, hud.bolts_chip, hud.call_chip, hud.map])
	out.append(hud.back_rect())
	out.append(hud.arrows.arrow_rect(Steer.Kind.LEFT))
	out.append(hud.arrows.arrow_rect(Steer.Kind.RIGHT))
	return out


# Every text of the count on one HUD, then once more after the screen is laid out again, as after a pause.
func _walk_count(hud: Control, shown: Array, race: FakeRace, what: String) -> void:
	var said: Array[String] = []
	var card_highs: Dictionary[float, bool] = {}
	for left: float in [3.0, 2.0, 1.0, 0.0]:
		race.countdown_s = left
		for laid_again: bool in [false, true]:
			if laid_again:
				hud.call("lay_out", shown[1])
			if hud is PartyHud:
				(hud as PartyHud).refresh(race, 0.0)
			else:
				(hud as Hud).refresh(race, Steer.Kind.NONE, 0.0)
			await settle()
			var chip: Control = hud.get("count_chip")
			var label: Label = chip.get("label")
			check(chip.is_visible_in_tree(), "%s: no count at %s" % [what, left])
			var others: Array[Rect2] = (_boxes((hud as PartyHud).ranking.parts()) if hud is PartyHud
				else _alone_parts(hud as Hud))
			eq(_count_faults(chip, label, shown, others), [] as Array[String], "%s %s" % [what, label.text])
			card_highs[chip.size.y] = true
			if not laid_again:
				said.append(label.text)
	eq(said, ["3", "2", "1", "Go!"] as Array[String], what + ": the count")
	eq(card_highs.size(), 1, "%s: card heights %s" % [what, card_highs.keys()])


func _check_shown(shown: Array) -> void:
	for track in TRACKS:
		var alone := Hud.new()
		await mount(alone, shown[0])
		alone.lay_out(shown[1])
		await _walk_count(alone, shown, _race(track, 0), "alone %s %s" % [track, shown[0]])
		unmount()
		for players: int in [1, 4]:
			var party := PartyHud.new()
			await mount(party, shown[0])
			party.lay_out(shown[1])
			await _walk_count(party, shown, _race(track, players), "party of %d %s %s" % [players, track, shown[0]])
			unmount()


func test_the_count_is_in_the_middle_of_a_844x390_phone() -> void:
	await _check_shown(SHOWN[0])


func test_the_count_is_in_the_middle_of_a_956x440_phone() -> void:
	await _check_shown(SHOWN[1])


func test_the_count_is_in_the_middle_of_a_1280x800_tablet() -> void:
	await _check_shown(SHOWN[2])


func test_the_count_is_in_the_middle_of_a_2560x1600_tablet() -> void:
	await _check_shown(SHOWN[3])


func test_the_count_is_in_the_middle_of_a_1920x1080_tv() -> void:
	await _check_shown(SHOWN[4])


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


func _meets_box(shape: PackedVector2Array, box: Rect2) -> bool:
	var square := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end,
		Vector2(box.position.x, box.end.y)])
	return not Geometry2D.intersect_polygons(shape, square).is_empty()


func _place_px(safe: Rect2) -> int:
	var high := safe.size.y * PLACE_SHARE
	if safe.size.x < safe.size.y * WIDE_ASPECT:
		high = minf(high, safe.size.x * PLACE_WIDE_SHARE)
	return roundi(high)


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


# What the finish place breaks on screen i in this picture.
func _broken(run: Run, i: int, car: Array[PackedVector2Array]) -> Array[String]:
	var hud := run.huds[i]
	var size := Vector2(SCREENS[i])
	var box := hud.count_chip.get_global_rect()
	var out: Array[String] = []
	var place := Outline.to_pixels(size)
	for outline in car:
		if _meets_box(place * outline, box):
			out.append("over the car")
			break
	if not _safe(i).grow(0.5).encloses(box):
		out.append("outside the safe area")
	var others := _others(hud)
	for name: String in others.shapes:
		if _meets_box(others.shapes[name], box):
			out.append("over the " + name)
	var label := hud.count_chip.label
	if label.get_theme_font_size("font_size") != _place_px(_safe(i)):
		out.append("font %d" % label.get_theme_font_size("font_size"))
	if not box.grow(0.5).encloses(label.get_global_rect()) or label.size.x < label.get_minimum_size().x:
		out.append("text clipped")
	return out


# Judges this picture in every view and tilt on every screen. The view changes under a running HUD, as a saved setting
# changed behind a panel would.
func _judge_place(run: Run) -> void:
	var views: Array[CameraAbove.View] = [CameraAbove.View.NEAR, CameraAbove.View.FAR, CameraAbove.View.BEHIND]
	for view in views:
		for tilt: float in (TILTS if view != CameraAbove.View.BEHIND else [50.0] as Array[float]):
			run.world.set_camera_view(view, tilt)
			var car := Outline.seen(run.world.camera, _outline.parts(run.world))
			for i in run.huds.size():
				var hud := run.huds[i]
				if not hud.count_chip.visible:
					continue
				hud.refresh(run.session, Steer.Kind.NONE, 0.0)
				run.seen_texts[hud.count_chip.label.text] = true
				for fault in _broken(run, i, car):
					var key := "%s %dx%d: %s" % [CameraAbove.View.find_key(view), SCREENS[i].x, SCREENS[i].y, fault]
					run.faults[key] = int(run.faults.get(key, 0)) + 1


# On to the player's finish, then the place for as long as it shows. Only the rules run until then.
func _place_faults_at(speed: float) -> void:
	var run := await _new_run(speed)
	while not run.session.player_finished() and not run.session.race_over():
		run.session.run_for(RaceSession.MAX_CATCH_UP_S)
	check(run.session.player_finished(), "the player's car never finished")
	_step(run, STEP_S)
	for n in FINISH_PICTURES:
		if n % EVERY == 0:
			_judge_place(run)
		_step(run, STEP_S)
	check(run.seen_texts.size() == 1, "the finish place was never judged: %s" % [run.seen_texts.keys()])
	eq(run.faults.keys(), [], "faults at speed %s" % speed)


func test_the_finish_place_keeps_clear_at_car_speed_1() -> void:
	await _place_faults_at(1.0)


func test_the_finish_place_keeps_clear_at_car_speed_2() -> void:
	await _place_faults_at(2.0)


func test_the_finish_place_keeps_clear_at_car_speed_5() -> void:
	await _place_faults_at(5.0)


# "Go!" stays 1 s of race time: with pictures of 0.1 s it is in the one that starts the race and in nine more.
func test_go_stays_a_second_in_the_race_for_one_and_on_the_partys_screen() -> void:
	var alone := Hud.new()
	await mount(alone, SCREENS[0])
	alone.lay_out(_safe(0))
	var party := PartyHud.new()
	alone.get_parent().add_child(party)
	party.lay_out(_safe(0))
	var one := _race("loop_b", 0)
	var four := _race("loop_b", 4)
	var shown := Vector2i.ZERO
	for n in 20:
		one.countdown_s = 0.05 if n == 0 else 0.0
		four.countdown_s = one.countdown_s
		alone.refresh(one, Steer.Kind.NONE, 0.1)
		party.refresh(four, 0.1)
		if n > 0:
			shown.x += int(alone.count_chip.visible and alone.count_chip.label.text == "Go!")
			shown.y += int(party.count_chip.visible and party.count_chip.label.text == "Go!")
	eq(shown, Vector2i(10, 10), "pictures with Go!, for one and for the party")


# The finish place stays 2 s; a little more shows that it has left.
func test_the_last_call_waits_while_the_finish_place_shows() -> void:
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
		check(not hud.call_chip.visible, "%s: the last call shows with the place" % SCREENS[i])
		hud.refresh(race, Steer.Kind.NONE, 2.1)
		check(not hud.count_chip.visible, "%s: the place stays" % SCREENS[i])
		check(hud.call_chip.visible, "%s: the last call never comes back" % SCREENS[i])
		eq(hud.call_chip.says(), "Last call! 10", "the last call at %s" % SCREENS[i])
		unmount()
