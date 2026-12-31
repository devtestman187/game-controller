## The race's chips stand in one column at the left edge, so that the middle of the screen is the car's, and the place at
## the finish under it; the count stands apart from them, in the middle. On a screen narrower than 16:9 the texts follow
## the width.
extends "res://tests/case.gd"

const FakeRace := preload("res://tests/fake_race.gd")
const Hud := preload("res://scripts/race/race_hud.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Steer := preload("res://scripts/rally/steer.gd")

## A 956x440 and an 844x390 phone with their notches (safe 862x419 and 750x369), a 4:3 tablet and a 1080p screen.
const SCREENS: Array[Vector2i] = [Vector2i(956, 440), Vector2i(844, 390), Vector2i(1024, 768), Vector2i(1920, 1080)]
const NOTCHES: Array[Vector4] = [Vector4(47, 0, 47, 21), Vector4(47, 0, 47, 21), Vector4(0, 0, 0, 0),
	Vector4(0, 0, 0, 0)]
## Font sizes by hand. Text: 0.06 of the safe height (25.14, 22.14, 46.08, 64.8), on the tablet 0.029 of the width
## (29.7): at 0.031 "Last call! 10" still met the car at a tilt of 40 degrees, the flattest then. The finish place: 0.2 of
## the height (83.8, 73.8, 153.6, 216), on the tablet 0.11 of the width (112.6).
const TEXT_PX: Array[int] = [25, 22, 30, 65]
const PLACE_PX: Array[int] = [84, 74, 113, 216]
## The numbers beside the marks' pictures: the lap's and the last call's are 1.45 times the text, the bolts' 1.3 times,
## the place's suffix 0.45 of the place; each rounded from the text's or place's whole pixels.
const BIG_PX: Array[int] = [36, 32, 44, 94]
const BOLT_PX: Array[int] = [33, 29, 39, 85]
const SUFFIX_PX: Array[int] = [38, 33, 51, 97]
## The least the last call's words may shrink to: 14 px, or 2.5% of the screen's height.
const LEAST_WORD_PX: Array[int] = [14, 14, 20, 27]
## The map's width by hand. Beside the car's band: half the safe width less 0.58 of the safe height (431 - 243.0,
## 375 - 214.0, 960 - 626.4); on the tablet 0.2 of the width (204.8).
const MAP_PX: Array[float] = [187.98, 160.98, 204.8, 333.6]
## The gap and the edge room, as a share of the safe height.
const GAP_SHARE := 0.02


func _safe(i: int) -> Rect2:
	var notch := NOTCHES[i]
	return Rect2(notch.x, notch.y, SCREENS[i].x - notch.x - notch.z, SCREENS[i].y - notch.y - notch.w)


## The HUD with every text at its longest and the count showing.
func _hud(i: int, race: FakeRace) -> Hud:
	race.lap_shown = 10
	race.bolts_shown = 99
	race.countdown_s = 3.0
	var hud := Hud.new()
	await mount(hud, SCREENS[i])
	hud.lay_out(_safe(i))
	hud.refresh(race, Steer.Kind.NONE, 0.0)
	await settle()
	return hud


func _race() -> FakeRace:
	var options := Options.new()
	options.laps = 10
	return FakeRace.new(options, 1)


# Each part stands a gap under the one before it, all at the same left edge.
func _column(parts: Array[Control], safe: Rect2, what: String) -> void:
	var gap := safe.size.y * GAP_SHARE
	var want := safe.position + Vector2(gap, gap)
	for n in parts.size():
		var box := parts[n].get_global_rect()
		check(box.position.distance_to(want) < 0.5, "%s part %d at %s, want %s" % [what, n, box.position, want])
		want.y = box.end.y + gap


# The race starts and "Go!" leaves: 1 s of race time after the countdown, a little more here.
func _end_count(hud: Hud, race: FakeRace) -> void:
	race.countdown_s = 0.0
	hud.refresh(race, Steer.Kind.NONE, 0.0)
	hud.refresh(race, Steer.Kind.NONE, 2.0)
	await settle()


# Nothing of the HUD that shows lies outside the safe area or over another part.
func _apart(hud: Hud, i: int, chips: Array[Control], what: String) -> void:
	var boxes: Array[Rect2] = [hud.map.get_global_rect(), hud.back_rect(),
		hud.arrows.arrow_rect(Steer.Kind.LEFT), hud.arrows.arrow_rect(Steer.Kind.RIGHT)]
	for chip in chips:
		check(chip.visible, "%s: a part is hidden at %s" % [what, SCREENS[i]])
		boxes.append(chip.get_global_rect())
	for a in boxes.size():
		check(_safe(i).grow(0.5).encloses(boxes[a]), "%s: %s outside at %s" % [what, boxes[a], SCREENS[i]])
		for b in range(a + 1, boxes.size()):
			check(not boxes[a].intersects(boxes[b]), "%s: parts %d and %d overlap at %s" % [what, a, b, SCREENS[i]])


func test_the_chips_stand_in_a_column_and_the_count_apart_from_it_without_the_last_call() -> void:
	for i in SCREENS.size():
		var race := _race()
		race.last_call_s = 10.0
		var hud: Hud = await _hud(i, race)
		check(not hud.call_chip.visible, "%s: the last call shows with the count" % SCREENS[i])
		var parts: Array[Control] = [hud.place_chip, hud.lap_chip, hud.bolts_chip]
		_column(parts, _safe(i), "%s with the count" % SCREENS[i])
		var middle := hud.count_chip.get_global_rect().get_center()
		check(middle.distance_to(Vector2(SCREENS[i]) / 2.0) < 1.0, "%s: the count at %s" % [SCREENS[i], middle])
		await _end_count(hud, race)
		parts.append(hud.call_chip)
		_column(parts, _safe(i), "%s with the last call" % SCREENS[i])
		unmount()


func test_the_column_overlaps_nothing_of_the_hud() -> void:
	for i in SCREENS.size():
		var race := _race()
		race.last_call_s = 10.0
		var hud: Hud = await _hud(i, race)
		_apart(hud, i, [hud.place_chip, hud.lap_chip, hud.bolts_chip, hud.count_chip], "with the count")
		await _end_count(hud, race)
		_apart(hud, i, [hud.place_chip, hud.lap_chip, hud.bolts_chip, hud.call_chip], "with the last call")
		unmount()


func test_the_map_leaves_the_car_its_band() -> void:
	for i in SCREENS.size():
		var hud: Hud = await _hud(i, _race())
		var wide := hud.map.get_global_rect().size.x
		check(absf(wide - MAP_PX[i]) < 0.5, "map %.2f wide at %s, want %.2f" % [wide, SCREENS[i], MAP_PX[i]])
		unmount()


func test_the_texts_follow_the_width_only_on_a_narrow_screen() -> void:
	for i in SCREENS.size():
		var hud: Hud = await _hud(i, _race())
		var at := "at %s" % SCREENS[i]
		eq(hud.place_chip.label.get_theme_font_size("font_size"), PLACE_PX[i], "the place number " + at)
		eq(hud.place_chip.tail.get_theme_font_size("font_size"), SUFFIX_PX[i], "the suffix " + at)
		eq(hud.lap_chip.label.get_theme_font_size("font_size"), BIG_PX[i], "the lap " + at)
		eq(hud.lap_chip.tail.get_theme_font_size("font_size"), TEXT_PX[i], "of 10 " + at)
		eq(hud.bolts_chip.label.get_theme_font_size("font_size"), BOLT_PX[i], "the bolts " + at)
		# The last call shows once the count has left.
		var called := _race()
		called.last_call_s = 10.0
		await _end_count(hud, called)
		eq(hud.call_chip.label.get_theme_font_size("font_size"), BIG_PX[i], "the call's seconds " + at)
		var words := hud.call_chip.lead.get_theme_font_size("font_size")
		check(hud.call_chip.lead.visible and words <= TEXT_PX[i] and words >= LEAST_WORD_PX[i],
			"the call's words are %d px %s" % [words, at])
		var done := _race()
		done.sim.cars[RaceSession.PLAYER_ID].finished = true
		hud.refresh(done, Steer.Kind.NONE, 0.0)
		eq(hud.count_chip.label.get_theme_font_size("font_size"), PLACE_PX[i], "the place at %s" % SCREENS[i])
		unmount()
