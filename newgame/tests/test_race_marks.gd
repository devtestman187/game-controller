## The race for one's flat layer after sketch A (owner, Dec 31): no boxes, a big golden place, a flag before "2 of 5", a
## bolt before its count, a clock before the last call's seconds; all outlined so that they read over every ground.
extends "res://tests/case.gd"

const FakeRace := preload("res://tests/fake_race.gd")
const Hud := preload("res://scripts/race/race_hud.gd")
const Mark := preload("res://scripts/race/race_mark.gd")
const Corner := preload("res://scripts/race/race_corner.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Style := preload("res://scripts/style.gd")
const Readability := preload("res://tests/readability.gd")

const SCREENS: Array[Vector2i] = [Vector2i(844, 390), Vector2i(956, 440), Vector2i(1280, 800), Vector2i(1920, 1080)]
const NOTCH_PX := 47.0
const BAR_PX := 21.0
## Road, grass (speed_kit.gd), gravel and water (race_whale_mesh.gd).
const GROUNDS: Array[Color] = [Color("e9e2d2"), Color("b9dda8"), Color("c08f50"), Color("86d8e2")]
const LEAST_CONTRAST := 4.5


static func _safe(screen: Vector2i) -> Rect2:
	return Rect2(NOTCH_PX, 0, screen.x - 2.0 * NOTCH_PX, screen.y - BAR_PX)


static func _lum(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * f.call(c.r) + 0.7152 * f.call(c.g) + 0.0722 * f.call(c.b)


static func _contrast(a: Color, b: Color) -> float:
	return (maxf(_lum(a), _lum(b)) + 0.05) / (minf(_lum(a), _lum(b)) + 0.05)


## Every text at its longest: lap 5 of 5, 12 bolts, a last call of 12 s.
func _hud(screen: Vector2i, race: FakeRace = null) -> Hud:
	if race == null:
		race = _race()
	var hud := Hud.new()
	hud.add_child(Camera3D.new())
	await mount(hud, screen)
	hud.lay_out(_safe(screen))
	hud.refresh(race, Steer.Kind.NONE, 0.0)
	await settle()
	return hud


func _race() -> FakeRace:
	var options := Options.new()
	options.laps = 5
	var race := FakeRace.new(options, 1)
	race.lap_shown = 5
	race.bolts_shown = 12
	race.last_call_s = 12.0
	return race


func _marks(hud: Hud) -> Array[Mark]:
	return [hud.place_chip, hud.lap_chip, hud.bolts_chip, hud.call_chip]


func _labels(mark: Mark) -> Array[Label]:
	var out: Array[Label] = []
	for part: Label in [mark.lead, mark.label, mark.tail]:
		if part.visible and part.text != "":
			out.append(part)
	return out


func test_a_mark_is_laid_out_anew_only_for_other_sizes() -> void:
	var mark := Mark.new()
	await mount(mark, Vector2i(400, 200))
	var fits: Array[Vector2] = []
	mark.changed.connect(func() -> void: fits.append(mark.size))
	mark.show_parts("", "2", "nd")
	mark.set_sizes(40, 20)
	eq(fits.size(), 2, "the words and the first sizes")
	mark.set_sizes(40, 20)
	eq(fits.size(), 2, "the same sizes again")
	mark.set_sizes(40, 20, 90.0)
	mark.set_sizes(41, 20, 90.0)
	eq(fits.size(), 4, "another width, and another size")


func test_the_place_is_a_number_with_its_small_suffix() -> void:
	for case: Array in [[0, "1", "st"], [1, "2", "nd"], [2, "3", "rd"], [3, "4", "th"]]:
		var race := _race()
		var order: Array[String] = ["cpu1", "cpu2", "cpu3"]
		order.insert(case[0], "you")
		race.order = order
		var hud: Hud = await _hud(SCREENS[0], race)
		var mark: Mark = hud.place_chip
		eq(mark.label.text, case[1], "number")
		eq(mark.tail.text, case[2], "suffix")
		eq(mark.says(), str(case[1]) + str(case[2]), "words")
		check(mark.tail.get_theme_font_size("font_size") < mark.label.get_theme_font_size("font_size") * 0.6,
			"the suffix is small")
		unmount()


func test_lap_bolts_and_last_call_say_their_new_words() -> void:
	var hud: Hud = await _hud(SCREENS[3])
	eq(hud.lap_chip.says(), "5 of 5", "lap")
	eq(hud.bolts_chip.says(), "12", "bolts")
	eq(hud.call_chip.says(), "Last call! 12", "last call")
	eq([hud.lap_chip.icon, hud.bolts_chip.icon, hud.call_chip.icon], [Mark.Icon.FLAG, Mark.Icon.BOLT,
		Mark.Icon.CLOCK], "the pictures")
	unmount()


func test_the_last_calls_words_stay_in_front_on_every_screen() -> void:
	for screen in SCREENS:
		var hud: Hud = await _hud(screen)
		var mark: Mark = hud.call_chip
		check(mark.lead.visible and mark.lead.text == "Last call!", "words at %s" % screen)
		unmount()


func test_no_mark_has_a_box() -> void:
	var hud: Hud = await _hud(SCREENS[0])
	for mark in _marks(hud):
		eq(mark.find_children("*", "Panel", true, false).size() + (1 if mark.is_class("Panel") else 0), 0, "panels")
	check(not hud.map.is_class("Panel"), "the map has no card")
	unmount()


func test_every_text_is_outlined_and_reads_against_its_outline_over_any_ground() -> void:
	var hud: Hud = await _hud(SCREENS[0])
	var seen := 0
	for mark in _marks(hud):
		for text in _labels(mark):
			seen += 1
			var ink := text.get_theme_color("font_outline_color")
			var px := text.get_theme_font_size("font_size")
			eq(ink.a, 1.0, "%s: opaque outline" % text.text)
			check(text.get_theme_constant("outline_size") >= maxi(3, int(px * 0.1)), "%s: thick enough" % text.text)
			for fill in mark.fills(text):
				check(_contrast(fill, ink) >= LEAST_CONTRAST, "%s: %s on its outline" % [text.text, fill])
			for ground in GROUNDS:
				check(_contrast(ink, ground) >= LEAST_CONTRAST, "%s: outline on %s" % [text.text, ground])
	# "4" "th", "5" "of 5", "12", "Last call!" "12".
	eq(seen, 7, "texts looked at")
	unmount()


func test_the_texts_read_on_every_screen_and_the_columns_keep_off_the_car() -> void:
	for screen in SCREENS:
		for place: int in [0, 3]:
			var race := _race()
			var order: Array[String] = ["cpu1", "cpu2", "cpu3"]
			order.insert(place, "you")
			race.order = order
			var hud: Hud = await _hud(screen, race)
			var report := Readability.check(hud, Vector2(screen))
			eq(report.faults, [] as Array[String], "faults at %s" % screen)
			var safe := _safe(screen)
			# The column keeps to the left 30%.
			var band_left := safe.position.x + safe.size.x * 0.3
			# The map keeps to the right third, as before; the car against every part is test_race_count_place.gd's.
			var band_right := safe.position.x + safe.size.x * 0.7
			for mark in _marks(hud):
				var box := mark.get_global_rect()
				check(safe.grow(0.5).encloses(box), "%s outside safe at %s" % [box, screen])
				check(box.end.x <= band_left + 0.5, "%s %s reaches the car at %s" % [mark.says(), box, screen])
			check(hud.map.get_global_rect().position.x >= band_right - 0.5, "map at %s" % screen)
			unmount()


func test_the_marks_picture_is_drawn_anew_only_when_something_on_it_changes() -> void:
	var race := _race()
	var hud: Hud = await _hud(SCREENS[0], race)
	var before := hud.marks_picture.redraws
	for i in 5:
		hud.refresh(race, Steer.Kind.NONE, 0.1)
		await settle()
	eq(hud.marks_picture.redraws, before, "nothing changed")
	race.bolts_shown = 13
	hud.refresh(race, Steer.Kind.NONE, 0.1)
	check(hud.marks_picture.redraws > before, "the bolts changed")
	unmount()


func test_the_place_pops_when_a_place_is_gained_and_only_then() -> void:
	var race := _race()
	race.order = ["cpu1", "you", "cpu2", "cpu3"]
	var hud: Hud = await _hud(SCREENS[0], race)
	eq(hud.place_chip.scale, Vector2.ONE, "no pop for the first place shown")
	race.order = ["you", "cpu1", "cpu2", "cpu3"]
	hud.refresh(race, Steer.Kind.NONE, 0.15)
	check(hud.place_chip.scale.x > 1.15, "grown 0.15 s after the gain: %s" % hud.place_chip.scale)
	hud.refresh(race, Steer.Kind.NONE, 0.2)
	eq(hud.place_chip.scale, Vector2.ONE, "settled after 0.3 s")
	race.order = ["cpu1", "you", "cpu2", "cpu3"]
	hud.refresh(race, Steer.Kind.NONE, 0.15)
	eq(hud.place_chip.says(), "2nd", "the lost place")
	eq(hud.place_chip.scale, Vector2.ONE, "a loss only changes")
	unmount()


func test_a_race_started_over_in_the_middle_of_the_pop_draws_the_small_number() -> void:
	var race := _race()
	race.order = ["cpu1", "you", "cpu2", "cpu3"]
	var hud: Hud = await _hud(SCREENS[0], race)
	race.order = ["you", "cpu1", "cpu2", "cpu3"]
	hud.refresh(race, Steer.Kind.NONE, 0.15)
	check(hud.place_chip.scale.x > 1.15, "large in the middle of the pop: %s" % hud.place_chip.scale)
	await settle()
	# The next race says the same on every mark, so only the number's size differs from the picture drawn.
	var next := _race()
	next.order = race.order.duplicate()
	var before := hud.marks_picture.redraws
	hud.refresh(next, Steer.Kind.NONE, 0.0)
	eq(hud.place_chip.scale, Vector2.ONE, "the number's size in the new race")
	check(hud.marks_picture.redraws > before, "the picture still shows the large number")
	unmount()


func test_the_corner_of_the_party_pages_is_56_px_from_a_safe_height_of_400() -> void:
	# By hand: 0.13 of the height, at least 48 under a height of 400 and 56 from there:
	# 360 -> 46.8, so 48; 399 -> 51.87; 400 -> 52, so 56; 430 -> 55.9, so 56; 466 -> 60.58.
	for want: Array in [[360.0, 48.0], [399.0, 51.87], [400.0, 56.0], [430.0, 56.0], [466.0, 60.58]]:
		var safe := Rect2(0, 0, 900, float(want[0]))
		var tall := Hud.corner_rect(safe).size.y
		check(absf(tall - float(want[1])) < 0.001, "%s px tall at a height of %s, want %s" % [tall, want[0], want[1]])


func test_the_corner_button_is_round_top_right_and_large_enough() -> void:
	var least: Array[float] = [48.0, 56.0, 56.0, 56.0]
	for i in SCREENS.size():
		var safe := _safe(SCREENS[i])
		var rect := Corner.rect(safe)
		eq(rect.size.x, rect.size.y, "round at %s" % SCREENS[i])
		check(rect.size.x >= least[i], "%s under %s at %s" % [rect.size.x, least[i], SCREENS[i]])
		check(safe.encloses(rect), "inside at %s" % SCREENS[i])
		check(safe.end.x - rect.end.x <= safe.size.y * 0.05 and rect.position.y - safe.position.y <= safe.size.y * 0.05,
			"in the top right at %s" % SCREENS[i])


func test_the_round_button_keeps_its_name_and_presses_and_has_no_word() -> void:
	var button := Style.button("Pause")
	button.name = "PauseRace"
	var pressed: Array[int] = [0]
	button.pressed.connect(func() -> void: pressed[0] += 1)
	await mount(button, SCREENS[0])
	Corner.make_round(button, Rect2(100, 100, 60, 60), Corner.Kind.PAUSE)
	eq(button.text, "", "no word")
	eq(String(button.name), "PauseRace", "name")
	eq(button.get_rect(), Rect2(100, 100, 60, 60), "place")
	var box := button.get_theme_stylebox("normal") as StyleBoxFlat
	eq(box.corner_radius_top_left, 30, "a circle")
	button.pressed.emit()
	eq(pressed[0], 1, "pressed")
	eq(button.get_child_count(), 1, "one drawing")
	Corner.make_round(button, Rect2(100, 100, 60, 60), Corner.Kind.BACK)
	eq(button.get_child_count(), 1, "made round again, still one drawing")
	unmount()
