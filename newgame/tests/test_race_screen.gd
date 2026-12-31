extends "res://tests/case.gd"
## The flat parts of the race: the HUD and the two cards, their words, places on screen and buttons.

const Readability := preload("res://tests/readability.gd")
const FakeRace := preload("res://tests/fake_race.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Hud := preload("res://scripts/race/race_hud.gd")
const Card := preload("res://scripts/race/race_card.gd")
const StartCard := preload("res://scripts/race/race_start_card.gd")
const PlacesCard := preload("res://scripts/race/race_places_card.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const SCREENS: Array[Vector2i] = [Vector2i(844, 390), Vector2i(956, 440), Vector2i(1280, 800), Vector2i(1920, 1080)]
## A notch on each side and a home bar below.
const NOTCH_PX := 47.0
const BAR_PX := 21.0


static func _safe(screen: Vector2i) -> Rect2:
	return Rect2(NOTCH_PX, 0, screen.x - 2.0 * NOTCH_PX, screen.y - BAR_PX)


static func _options(laps: int) -> Options:
	var options := Options.new()
	options.laps = laps
	return options


## Every text at its longest: with the count showing, or (countdown_s 0) with the last call, which waits while the
## count shows.
func _full_hud(screen: Vector2i, countdown_s := 3.0) -> Hud:
	var race := FakeRace.new(_options(10), 1)
	race.lap_shown = 10
	race.bolts_shown = 99
	race.countdown_s = countdown_s
	race.last_call_s = 10.0
	var hud := Hud.new()
	# The HUD lies over the 3D world, so every text needs its own card.
	hud.add_child(Camera3D.new())
	await mount(hud, screen)
	hud.lay_out(_safe(screen))
	hud.refresh(race, Steer.Kind.LEFT, 0.0)
	await settle()
	return hud


## Every visible control that draws something, but not the full-screen holders.
static func _drawn(root: Node, out: Array[Control]) -> Array[Control]:
	for child in root.get_children():
		# The marks are drawn into a picture of their own, where they keep their places on the screen.
		if child is SubViewport:
			_drawn(child, out)
			continue
		var control := child as Control
		if control == null or not control.visible:
			continue
		if control is Panel or control is Label or control is Button or control is ColorRect:
			out.append(control)
		_drawn(control, out)
	return out


func _inside_safe(root: Node, screen: Vector2i) -> void:
	var safe := _safe(screen).grow(0.5)
	for control in _drawn(root, []):
		var box := control.get_global_rect()
		check(safe.encloses(box), "%s %s outside safe %s at %s" % [control.name, box, safe, screen])


func _readable(root: Node, screen: Vector2i, texts: int) -> void:
	var report := Readability.check(root, Vector2(screen))
	eq(report.faults, [] as Array[String], "faults at %s" % screen)
	eq(report.seen, texts, "texts at %s" % screen)


func test_the_hud_reads_at_every_size_and_stays_in_the_safe_area() -> void:
	for screen in SCREENS:
		for countdown_s: float in [3.0, 0.0]:
			var hud: Hud = await _full_hud(screen, countdown_s)
			# The place's number and suffix, the lap's number and "of 10", the bolts; then the countdown, or the last
			# call's words and number.
			_readable(hud, screen, 6 if countdown_s > 0.0 else 7)
			_inside_safe(hud, screen)
			unmount()


func test_the_hud_parts_never_cover_each_other() -> void:
	for screen in SCREENS:
		for countdown_s: float in [3.0, 0.0]:
			var hud: Hud = await _full_hud(screen, countdown_s)
			var boxes: Array[Rect2] = [hud.place_chip.get_global_rect(), hud.lap_chip.get_global_rect(),
				hud.bolts_chip.get_global_rect(), hud.map.get_global_rect(), hud.arrows.arrow_rect(Steer.Kind.LEFT),
				hud.arrows.arrow_rect(Steer.Kind.RIGHT),
				(hud.count_chip if countdown_s > 0.0 else hud.call_chip).get_global_rect()]
			for i in boxes.size():
				check(boxes[i].has_area(), "part %d is empty at %s" % [i, screen])
				for j in range(i + 1, boxes.size()):
					check(not boxes[i].intersects(boxes[j]), "parts %d and %d overlap at %s" % [i, j, screen])
			unmount()


func test_the_arrows_sit_in_the_lower_corners_clear_of_the_car() -> void:
	for screen in SCREENS:
		var hud: Hud = await _full_hud(screen)
		var safe := _safe(screen).grow(0.5)
		var left := hud.arrows.arrow_rect(Steer.Kind.LEFT)
		var right := hud.arrows.arrow_rect(Steer.Kind.RIGHT)
		check(safe.encloses(left) and safe.encloses(right), "arrows %s %s in %s" % [left, right, safe])
		# The car and the road ahead take the middle half of the width.
		check(left.end.x < screen.x * 0.25, "left arrow %s at %s" % [left, screen])
		check(right.position.x > screen.x * 0.75, "right arrow %s at %s" % [right, screen])
		check(left.position.y > screen.y * 0.6 and right.position.y > screen.y * 0.6, "arrows low at %s" % screen)
		check(left.size.y >= screen.y * 0.15, "a big arrow at %s: %s" % [screen, left.size])
		unmount()


func test_the_hud_lets_every_touch_through() -> void:
	var hud: Hud = await _full_hud(SCREENS[0])
	var all := _drawn(hud, [])
	all.append(hud)
	all.append(hud.arrows)
	for control in all:
		eq(control.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s takes input" % control.name)
	unmount()


func test_the_hud_shows_place_lap_and_bolts_of_the_session() -> void:
	var race := FakeRace.new(_options(5), 1)
	race.order = ["cpu1", "you", "cpu2", "cpu3"]
	race.lap_shown = 2
	race.bolts_shown = 7
	var hud := Hud.new()
	await mount(hud, SCREENS[0])
	hud.refresh(race, Steer.Kind.NONE, 0.1)
	eq(hud.place_chip.says(), "2nd", "place")
	eq(hud.lap_chip.says(), "2 of 5", "lap")
	eq(hud.bolts_chip.says(), "7", "bolts")
	for place: Array in [[0, "1st"], [2, "3rd"], [3, "4th"]]:
		var order: Array[String] = ["cpu1", "cpu2", "cpu3"]
		order.insert(place[0], "you")
		race.order = order
		hud.refresh(race, Steer.Kind.NONE, 0.1)
		eq(hud.place_chip.says(), place[1], "place")
	unmount()


func test_the_countdown_goes_3_2_1_go_and_leaves() -> void:
	var race := FakeRace.new(_options(3), 1)
	var hud := Hud.new()
	await mount(hud, SCREENS[0])
	for step: Array in [[3.0, "3"], [2.01, "3"], [2.0, "2"], [0.5, "1"]]:
		race.countdown_s = step[0]
		hud.refresh(race, Steer.Kind.NONE, 0.1)
		eq(hud.count_chip.label.text, step[1], "at %s s" % step[0])
		check(hud.count_chip.visible, "count shows at %s s" % step[0])
	race.countdown_s = 0.0
	hud.refresh(race, Steer.Kind.NONE, 0.1)
	eq(hud.count_chip.label.text, "Go!", "start")
	# Go stays for 1 s of race time.
	hud.refresh(race, Steer.Kind.NONE, 0.9)
	check(hud.count_chip.visible, "Go still shows after 0.9 s")
	hud.refresh(race, Steer.Kind.NONE, 0.2)
	check(not hud.count_chip.visible, "Go has left after 1.1 s")
	unmount()


func test_a_real_race_starts_at_3_in_first_place() -> void:
	var race := RaceSession.new(_options(5), 1)
	var hud := Hud.new()
	await mount(hud, SCREENS[0])
	hud.refresh(race, Steer.Kind.NONE, 0.0)
	# loop_b starts one car a row, players before computer cars, so a lone player is in front; the countdown is 3 s.
	eq(hud.count_chip.label.text, "3", "countdown")
	eq(hud.place_chip.says(), "1st", "place")
	eq(hud.lap_chip.says(), "1 of 5", "lap")
	eq(hud.bolts_chip.says(), "0", "bolts")
	check(not hud.call_chip.visible, "no last call")
	unmount()


func test_the_last_call_shows_its_seconds() -> void:
	var race := FakeRace.new(_options(3), 1)
	var hud := Hud.new()
	await mount(hud, SCREENS[0])
	hud.refresh(race, Steer.Kind.NONE, 0.1)
	check(not hud.call_chip.visible, "hidden before")
	race.last_call_s = 6.4
	hud.refresh(race, Steer.Kind.NONE, 0.1)
	check(hud.call_chip.visible, "shown")
	eq(hud.call_chip.says(), "Last call! 7", "seconds round up")
	unmount()


func test_an_arrow_is_lit_while_its_side_is_held() -> void:
	var race := FakeRace.new(_options(3), 1)
	var hud := Hud.new()
	await mount(hud, SCREENS[0])
	for side: Steer.Kind in [Steer.Kind.LEFT, Steer.Kind.RIGHT, Steer.Kind.NONE]:
		hud.refresh(race, side, 0.1)
		eq(hud.arrows.lit, side, "lit side")
	unmount()


func test_the_map_of_loop_a_has_a_dot_for_every_car_where_it_is() -> void:
	var options := _options(3)
	options.track_id = "loop_a"
	var race := FakeRace.new(options, 1)
	# The board is 14 tiles wide, so these are at (1/2, 1/4), (1/4, 1/2), (3/4, 1/2) and (1/2, 3/4) of the map.
	var places: Dictionary[String, Vector2] = {"you": Vector2(7, 3.5), "cpu1": Vector2(3.5, 7),
		"cpu2": Vector2(10.5, 7), "cpu3": Vector2(7, 10.5)}
	var shares: Dictionary[String, Vector2] = {"you": Vector2(0.5, 0.25), "cpu1": Vector2(0.25, 0.5),
		"cpu2": Vector2(0.75, 0.5), "cpu3": Vector2(0.5, 0.75)}
	for id in places:
		var car: RallyCar = race.sim.cars[id]
		car.x = places[id].x
		car.y = places[id].y
	var hud := Hud.new()
	await mount(hud, SCREENS[0])
	hud.lay_out(_safe(SCREENS[0]))
	hud.refresh(race, Steer.Kind.NONE, 0.1)
	var side := hud.map.size.x
	check(side > 0.0 and is_equal_approx(side, hud.map.size.y), "a square map: %s" % hud.map.size)
	for id in places:
		var at := hud.map.dot_at(id)
		# The board keeps 12 px off each side of the box: half the own head (38 px, 1.35 times the 28 px floor), 19 px,
		# less the margin of 7 px round the box (2% of the 369 px safe height).
		var want := Vector2.ONE * 12.0 + shares[id] * (side - 24.0)
		check(at.distance_to(want) < 0.01, "%s dot at %s, side %s" % [id, at, side])
	# The kit's first four colors: the player blue, then orange, purple and teal.
	eq(hud.map.dot_color("you"), Color("#3494f3"), "player color")
	eq(hud.map.dot_color("cpu1"), Color("#f58703"), "cpu1 color")
	eq(hud.map.dot_color("cpu2"), Color("#8124bd"), "cpu2 color")
	eq(hud.map.dot_color("cpu3"), Color("#1acfbe"), "cpu3 color")
	for id: String in ["cpu1", "cpu2", "cpu3"]:
		check(hud.map.dot_radius("you") > hud.map.dot_radius(id), "the player's dot is bigger than %s" % id)
		check(hud.map.dot_radius(id) > 0.0, "%s has a dot" % id)
	unmount()


func _card(card: Card, screen: Vector2i) -> void:
	card.add_child(Camera3D.new())
	await mount(card, screen)
	card.lay_out(_safe(screen))
	card.open()
	await settle()


func test_the_start_card_reads_at_every_size() -> void:
	for screen in SCREENS:
		var card := StartCard.new()
		await _card(card, screen)
		# Title, how to, Start, Sliders, Back.
		_readable(card, screen, 5)
		_inside_safe(card, screen)
		unmount()


func test_the_places_card_reads_at_every_size() -> void:
	for screen in SCREENS:
		var card := PlacesCard.new()
		card.show_places(["cpu2", "cpu1", "you", "cpu3"])
		await _card(card, screen)
		# Title, 4 rows, Again, Back.
		_readable(card, screen, 7)
		_inside_safe(card, screen)
		unmount()


func test_the_places_card_lists_the_cars_first_to_last() -> void:
	var card := PlacesCard.new()
	card.show_places(["cpu2", "cpu1", "you", "cpu3"])
	var texts: Array[String] = []
	for row in card.rows:
		texts.append(row.text)
	eq(texts, ["1st  Purple", "2nd  Orange", "3rd  You", "4th  Teal"] as Array[String], "rows")
	var colors: Array[Color] = []
	for swatch in card.swatches:
		colors.append(swatch.color)
	eq(colors, [Color("#8124bd"), Color("#f58703"), Color("#3494f3"), Color("#1acfbe")] as Array[Color], "colors")
	card.free()


func _press(vp: SubViewport, key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		vp.push_input(event)
	await settle()


func test_the_keys_move_over_the_start_cards_buttons_and_press_them() -> void:
	var card := StartCard.new()
	var vp: SubViewport = await mount(card, SCREENS[0])
	card.lay_out(_safe(SCREENS[0]))
	var heard: Array[String] = []
	card.start_pressed.connect(func() -> void: heard.append("start"))
	card.sliders_pressed.connect(func() -> void: heard.append("sliders"))
	card.back_pressed.connect(func() -> void: heard.append("back"))
	card.open()
	await _press(vp, KEY_ENTER)
	await _press(vp, KEY_RIGHT)
	await _press(vp, KEY_ENTER)
	await _press(vp, KEY_RIGHT)
	await _press(vp, KEY_ENTER)
	eq(heard, ["start", "sliders", "back"] as Array[String], "signals")
	unmount()


func test_the_places_cards_buttons_say_again_and_back() -> void:
	var card := PlacesCard.new()
	var vp: SubViewport = await mount(card, SCREENS[0])
	card.lay_out(_safe(SCREENS[0]))
	var heard: Array[String] = []
	card.again_pressed.connect(func() -> void: heard.append("again"))
	card.back_pressed.connect(func() -> void: heard.append("back"))
	card.open()
	await _press(vp, KEY_ENTER)
	await _press(vp, KEY_RIGHT)
	await _press(vp, KEY_ENTER)
	eq(heard, ["again", "back"] as Array[String], "signals")
	unmount()


func test_a_click_presses_a_button() -> void:
	var card := StartCard.new()
	var vp: SubViewport = await mount(card, SCREENS[0])
	card.lay_out(_safe(SCREENS[0]))
	card.open()
	await settle()
	var heard: Array[String] = []
	card.sliders_pressed.connect(func() -> void: heard.append("sliders"))
	eq(card.buttons.size(), 3, "buttons")
	if card.buttons.size() == 3:
		for down: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = card.buttons[1].get_global_rect().get_center()
			click.pressed = down
			vp.push_input(click)
	await settle()
	eq(heard, ["sliders"] as Array[String], "signals")
	unmount()


func _finish_player(race: FakeRace, order: Array[String]) -> void:
	(race.sim.cars["you"] as RallyCar).finished = true
	race.order = order


func test_finishing_shows_the_place_under_the_chips_for_2_s() -> void:
	for case: Array in [[0, "1st!"], [1, "2nd!"], [2, "3rd!"]]:
		var order: Array[String] = ["cpu1", "cpu2", "cpu3"]
		order.insert(case[0], "you")
		var race := FakeRace.new(_options(3), 1)
		var hud := Hud.new()
		await mount(hud, SCREENS[0])
		hud.lay_out(_safe(SCREENS[0]))
		hud.refresh(race, Steer.Kind.NONE, 0.1)
		check(hud.arrows.visible, "arrows while racing")
		_finish_player(race, order)
		race.last_call_s = 10.0
		hud.refresh(race, Steer.Kind.NONE, 0.1)
		eq(hud.count_chip.label.text, case[1], "the place")
		check(hud.count_chip.visible, "shown at once")
		check(not hud.arrows.visible, "the arrows leave")
		# Not the middle, which is the player's car: at the left, a margin of 0.02 of the safe height in from the
		# edge and under the chips.
		var safe := _safe(SCREENS[0])
		var at := hud.count_chip.get_global_rect().position
		var want := Vector2(safe.position.x + 0.02 * safe.size.y,
			hud.bolts_chip.get_global_rect().end.y + 0.02 * safe.size.y)
		check(at.distance_to(want) < 1.0, "at %s, want %s" % [at, want])
		hud.refresh(race, Steer.Kind.NONE, 1.9)
		check(hud.count_chip.visible, "still there after 1.9 s")
		hud.refresh(race, Steer.Kind.NONE, 0.2)
		check(not hud.count_chip.visible, "gone after 2.1 s")
		check(hud.call_chip.visible, "Last call stays")
		eq(hud.call_chip.says(), "Last call! 10", "Last call's words")
		check(not hud.arrows.visible, "no arrows afterwards")
		unmount()


func test_a_new_race_has_its_arrows_and_its_count_again() -> void:
	var done := FakeRace.new(_options(3), 1)
	var hud := Hud.new()
	await mount(hud, SCREENS[0])
	_finish_player(done, ["you", "cpu1", "cpu2", "cpu3"])
	hud.refresh(done, Steer.Kind.NONE, 0.1)
	check(not hud.arrows.visible, "finished")
	var next := FakeRace.new(_options(3), 2)
	next.countdown_s = 3.0
	hud.refresh(next, Steer.Kind.NONE, 0.1)
	check(hud.arrows.visible, "arrows back")
	eq(hud.count_chip.label.text, "3", "the count")
	check(hud.count_chip.visible, "the count shows")
	unmount()


func test_the_finish_place_reads_at_every_size() -> void:
	for screen in SCREENS:
		var hud: Hud = await _full_hud(screen)
		var race := FakeRace.new(_options(10), 1)
		race.last_call_s = 10.0
		_finish_player(race, ["cpu1", "you", "cpu2", "cpu3"])
		hud.refresh(race, Steer.Kind.NONE, 0.1)
		await settle()
		eq(hud.count_chip.label.text, "2nd!", "the place at %s" % screen)
		# The place (2 texts), the lap (2), the bolts and the finish place; the last call waits.
		_readable(hud, screen, 6)
		_inside_safe(hud, screen)
		check(not hud.call_chip.visible, "Last call with the place at %s" % screen)
		unmount()
