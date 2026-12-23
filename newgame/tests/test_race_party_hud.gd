## What lies over the big screen's party race: the lap and the drivers' heads, the count, the last call, and the places
## with Again and Back.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const Hud := preload("res://scripts/race/race_party_hud.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Readability := preload("res://tests/readability.gd")
const Map := preload("res://scripts/race/race_map.gd")

const SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1280, 800),
	Vector2i(956, 440)]
## The seat colors 0 to 3: blue, orange, purple, teal.
const SEAT_COLORS: Array[Color] = [Color("#2e86de"), Color("#f08a24"), Color("#8e5cc9"), Color("#1aa59a")]
## One 8-bit step of a color channel, and a little.
const COLOR_SLACK := 0.02


# Players s0.. in seat order, the computer driving them all (they are "away"), so that a race runs by itself.
func _session(colors: Array[int], laps := 3) -> RaceSession:
	var players: Array[RacePlayer] = []
	for color in colors:
		players.append(RacePlayer.new("s%d" % color, color))
	var options := Options.new()
	options.laps = laps
	var session := RaceSession.new(options, 5, players)
	for player in players:
		session.set_away(player.id, true)
	return session


func _hud(size: Vector2i) -> Hud:
	var hud := Hud.new()
	await mount(hud, size)
	hud.lay_out(Rect2(Vector2.ZERO, Vector2(size)))
	return hud


# Runs the race until the check holds; at most 3 minutes of race.
func _until(session: RaceSession, done: Callable) -> void:
	for i in 1800:
		if done.call():
			return
		session.run_for(0.1)
	check(false, "the race never got there")


func _cars_of(hud: Hud) -> Array[String]:
	var out: Array[String] = []
	for row in hud.ranking.rows:
		if row.visible:
			out.append(row.car)
	return out


func _near(got: Color, want: Color) -> bool:
	return absf(got.r - want.r) + absf(got.g - want.g) + absf(got.b - want.b) < COLOR_SLACK


# A point of the ring round a face, under the chin, where no hat and no feature reaches: (64, 119) of 128.
func _ring_color(picture: Texture2D) -> Color:
	if picture == null:
		return Color.BLACK
	return picture.get_image().get_pixel(64, 119)


func test_the_strip_has_every_head_in_place_order_and_follows_it() -> void:
	var session := _session([0, 1, 2, 3])
	var hud := await _hud(Vector2i(1280, 720))
	hud.refresh(session, 0.0)
	eq(_cars_of(hud), session.places(), "heads on the grid")
	var first := session.places()
	_until(session, func() -> bool: return session.places() != first)
	hud.refresh(session, 0.2)
	eq(_cars_of(hud), session.places(), "heads after a pass")
	for i in _cars_of(hud).size():
		var row := hud.ranking.rows[i]
		var seat := int(row.car.substr(1))
		check(_near(_ring_color(row.face.texture), SEAT_COLORS[seat]), "head %d is not seat %d's color" % [i, seat])
		check(i == 0 or row.position.y > hud.ranking.rows[i - 1].position.y, "head %d is not under the last" % i)


func test_a_lone_players_strip_has_the_computer_heads_too() -> void:
	var session := _session([2])
	var hud := await _hud(Vector2i(956, 440))
	hud.refresh(session, 0.0)
	var cars := _cars_of(hud)
	eq(cars.size(), 4, "heads with one player")
	# The colors left by seat 2: the computer cars take 0, 1 and 3.
	var want: Dictionary[String, int] = {"s2": 2, "cpu1": 0, "cpu2": 1, "cpu3": 3}
	for i in cars.size():
		check(_near(_ring_color(hud.ranking.rows[i].face.texture), SEAT_COLORS[want.get(cars[i], 0)]), "%s's color" % cars[i])


func test_each_seats_hat_makes_a_picture_of_its_own() -> void:
	var seen: Dictionary[int, bool] = {}
	for hat: String in ["ears", "antenna", "bow", "cap"]:
		var picture := Face.paint(SEAT_COLORS[0], hat)
		check(_near(_ring_color(picture), SEAT_COLORS[0]), "%s: the ring is not the car's color" % hat)
		seen[hash(picture.get_image().get_data())] = true
	eq(seen.size(), 4, "different pictures for four hats")


func test_the_lap_is_the_leaders() -> void:
	var session := _session([0, 1])
	var hud := await _hud(Vector2i(956, 440))
	hud.refresh(session, 0.0)
	eq(hud.ranking.lap.text, "Lap 1 of 3", "lap at the start")
	_until(session, func() -> bool: return session.lap_of(session.places()[0]) == 2)
	hud.refresh(session, 0.2)
	eq(hud.ranking.lap.text, "Lap 2 of 3", "lap once the leader is round")


func test_the_count_goes_3_2_1_go_and_leaves() -> void:
	var session := _session([0, 1])
	var hud := await _hud(Vector2i(956, 440))
	# Pictures a tenth of a second apart, over the 3 s countdown and 2 s more.
	var said: Array[String] = []
	var shown := 0
	for i in 50:
		hud.refresh(session, 0.0 if i == 0 else 0.1)
		if hud.count_chip.visible:
			shown += 1
			if said.is_empty() or said[-1] != hud.count_chip.label.text:
				said.append(hud.count_chip.label.text)
			check(hud.ranking.visible and not hud.ranking.lap.visible, "rows up and lap hidden under the count, picture %d" % i)
		session.run_for(0.1)
	eq(said, ["3", "2", "1", "Go!"] as Array[String], "the count")
	# 3 s of numbers and 1 s of "Go!" are 40 pictures; rounding may give one either way.
	check(absi(shown - 40) <= 1, "count shown for %d pictures, want 40" % shown)
	check(hud.ranking.visible and hud.ranking.lap.visible, "lap and rows after the count")


# The heads are the race's whole picture at the start: one head per car, in place order, under the count and "Go!".
func _count_keeps_heads(colors: Array[int], want_cars: int) -> void:
	var session := _session(colors)
	eq(session.places().size(), want_cars, "cars in the race")
	var hud := await _hud(Vector2i(956, 440))
	var shown := 0
	var with_heads := 0
	for i in 50:
		hud.refresh(session, 0.0 if i == 0 else 0.1)
		if hud.count_chip.visible:
			shown += 1
			if hud.ranking.visible and _cars_of(hud) == session.places():
				with_heads += 1
		session.run_for(0.1)
	check(shown > 0, "the count never showed")
	eq(with_heads, shown, "pictures under the count with one head per car, %d cars" % want_cars)


func test_the_heads_stay_under_the_count_with_two_players() -> void:
	await _count_keeps_heads([0, 1], 2)


func test_the_heads_stay_under_the_count_with_one_player() -> void:
	await _count_keeps_heads([2], 4)


func test_the_clock_is_there_only_in_the_last_call() -> void:
	var session := _session([0, 1], 1)
	var hud := await _hud(Vector2i(956, 440))
	_until(session, func() -> bool: return session.countdown_left_s() <= 0.0)
	hud.refresh(session, 0.1)
	check(not hud.call_chip.visible, "a clock while racing")
	_until(session, func() -> bool: return session.last_call_left_s() > 0.0)
	hud.refresh(session, 0.1)
	check(hud.call_chip.visible, "no clock in the last call")
	check(not hud.ranking.lap.visible and hud.ranking.visible, "the clock stands in the lap's place, over the rows")
	eq(hud.call_chip.label.text, "Last call! %d" % ceili(session.last_call_left_s()), "the clock's words")
	_until(session, func() -> bool: return session.race_over())
	hud.refresh(session, 0.1)
	check(not hud.call_chip.visible, "a clock after the race")


func test_the_places_card_lists_the_cars_first_to_last_in_their_colors() -> void:
	for colors: Array in [[1, 3], [0, 1, 2, 3]]:
		var typed: Array[int] = []
		typed.assign(colors)
		var session := _session(typed, 1)
		var hud := await _hud(Vector2i(1280, 720))
		hud.refresh(session, 0.0)
		check(not hud.card.visible, "places card before the end")
		_until(session, func() -> bool: return session.race_over())
		hud.refresh(session, 0.1)
		check(hud.card.visible, "no places card after the race")
		check(not hud.ranking.visible, "lap or rows under the card")
		var shown := hud.card.rows.filter(func(r: Label) -> bool: return r.is_visible_in_tree())
		eq(shown.size(), typed.size(), "rows")
		var order := session.places()
		for i in mini(shown.size(), order.size()):
			eq(hud.card.rows[i].text, ["1st", "2nd", "3rd", "4th"][i], "row %d" % i)
			var seat := int(order[i].substr(1))
			check(_near(_ring_color(hud.card.faces[i].texture), SEAT_COLORS[seat]), "row %d is not seat %d" % [i, seat])
		unmount()


func _press(vp: Viewport, key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		vp.push_input(event)
	await settle()


func test_again_has_the_remotes_focus_and_both_buttons_send() -> void:
	var session := _session([0, 1], 1)
	var hud := await _hud(Vector2i(956, 440))
	var sent: Array[String] = []
	hud.again_pressed.connect(func() -> void: sent.append("again"))
	hud.back_pressed.connect(func() -> void: sent.append("back"))
	_until(session, func() -> bool: return session.race_over())
	hud.refresh(session, 0.1)
	await settle()
	var vp := hud.get_viewport()
	var focused := vp.gui_get_focus_owner() as Button
	eq(focused.text if focused != null else "", "Again", "chosen first")
	await _press(vp, KEY_ENTER)
	await _press(vp, KEY_RIGHT)
	# A later picture leaves the choice where the player put it.
	hud.refresh(session, 0.1)
	await _press(vp, KEY_ENTER)
	eq(sent, ["again", "back"] as Array[String], "signals")


func test_a_new_race_starts_over_without_the_card() -> void:
	var session := _session([0, 1], 1)
	var hud := await _hud(Vector2i(956, 440))
	_until(session, func() -> bool: return session.race_over())
	hud.refresh(session, 0.1)
	hud.refresh(_session([2, 3]), 0.0)
	check(not hud.card.visible, "the last race's card stayed")
	eq(hud.count_chip.label.text, "3", "count of the new race")


# Road points as the big screen's camera shows them.
func _track_on_screen(view: View, session: RaceSession) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var track := session.sim.track
	for i in 400:
		for share: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
			var p := track.point_beside(track.length() * i / 400.0, share * track.road_width)
			out.append(view.camera.unproject_position(Map.to_world(track, p.x, p.y)))
	return out


# The faults of one state of the race at one screen size.
func _faults_at(size: Vector2i, session: RaceSession, card_up: bool, run_on_s := 0.0) -> Array[String]:
	var page := Node.new()
	var view := View.new()
	var hud := Hud.new()
	page.add_child(view)
	page.add_child(hud)
	await mount(page, size)
	view.show_session(session)
	hud.lay_out(Rect2(Vector2.ZERO, Vector2(size)))
	hud.refresh(session, 0.0)
	# For a state the HUD only reaches by having seen the one before.
	for i in roundi(run_on_s * 10.0):
		session.run_for(0.1)
		hud.refresh(session, 0.1)
	await settle()
	var faults: Array[String] = []
	var seen := Readability.check(page, Vector2(size))
	# The ranking has no panel (the sketch): its contrast is measured on the real picture, not against a panel.
	var found: Array[String] = seen.faults
	faults.append_array(found.filter(func(f: String) -> bool:
		return not (f.begins_with("Rank") and f.ends_with("no background panel over 3D"))))
	if seen.seen == 0:
		faults.append("no text at all")
	for text: Control in page.find_children("*", "Label", true, false) + page.find_children("*", "Button", true, false):
		if text.is_visible_in_tree() and text.get("text") != "":
			var px := text.get_theme_font_size("font_size")
			# The ranking's words are smaller, at least 27 px of 1080; the others keep 5 percent.
			var least := size.y * (0.025 if String(text.name).begins_with("Rank") else 0.05)
			if px < least - 0.01:
				faults.append("%s: %d px is under %.1f of %d" % [text.get("text"), px, least, size.y])
	if not card_up:
		faults.append_array(_covering(hud, _track_on_screen(view, session), view.car_boxes))
	unmount()
	return faults


# Parts of the middle that lie on the track or on each other. The count lies on no car as drawn either; the ranking and
# its clock may have one behind, and fade for it.
func _covering(hud: Hud, road: Array[Vector2], cars: Array[Rect2]) -> Array[String]:
	var faults: Array[String] = []
	var parts: Array[Control] = []
	if hud.ranking.visible:
		parts.append_array(hud.ranking.parts())
	for part: Control in [hud.call_chip, hud.count_chip]:
		if part.visible:
			parts.append(part)
	for i in parts.size():
		var box := parts[i].get_global_rect()
		var on := road.filter(func(p: Vector2) -> bool: return box.has_point(p)).size()
		if parts[i] == hud.count_chip:
			var met := cars.filter(func(c: Rect2) -> bool: return box.intersects(c)).size()
			if met > 0:
				faults.append("the count %s meets %d cars" % [box, met])
		if on > 0:
			faults.append("part %d %s covers %d track points" % [i, box, on])
		for j in range(i + 1, parts.size()):
			if box.intersects(parts[j].get_global_rect()):
				faults.append("parts %d and %d overlap" % [i, j])
	return faults


func _check_all_sizes(session: RaceSession, state: String, card_up := false) -> void:
	for size in SCREENS:
		var faults := await _faults_at(size, session, card_up)
		eq(faults, [] as Array[String], "%s at %s" % [state, size])


func test_the_count_reads_at_every_size() -> void:
	await _check_all_sizes(_session([0, 1, 2, 3]), "count")
	# "Go!" is the widest the count gets; it comes when the 3 s are over and stays for 1 s.
	for size in SCREENS:
		var faults := await _faults_at(size, _session([0, 1, 2, 3]), false, 3.5)
		eq(faults, [] as Array[String], "Go! at %s" % size)


# The count is the start's one signal: its digits are at least 8 percent of the screen's height.
func test_the_counts_digits_are_big_at_every_size() -> void:
	for size in SCREENS:
		var hud := await _hud(size)
		hud.refresh(_session([0, 1, 2, 3]), 0.0)
		eq(hud.count_chip.label.text, "3", "count at %s" % size)
		var px := hud.count_chip.label.get_theme_font_size("font_size")
		check(px >= size.y * 0.08, "count's digits are %d px, under 8 percent of %d" % [px, size.y])
		unmount()


func test_the_race_and_the_last_call_read_at_every_size() -> void:
	var session := _session([0, 1, 2, 3], 1)
	_until(session, func() -> bool: return session.countdown_left_s() <= 0.0)
	await _check_all_sizes(session, "racing")
	_until(session, func() -> bool: return session.last_call_left_s() > 0.0)
	await _check_all_sizes(session, "last call")


func test_the_places_read_at_every_size() -> void:
	var session := _session([0, 1, 2, 3], 1)
	_until(session, func() -> bool: return session.race_over())
	await _check_all_sizes(session, "places", true)
