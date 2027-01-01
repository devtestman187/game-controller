## The party race on the Host page: the "Rally" button, the race screen, Again, Back, and the phones over loopback.
extends "res://tests/join_page_case.gd"

const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Start := preload("res://scenes/start.tscn")
const StartPage := preload("res://scripts/start.gd")
const HostRally := preload("res://scripts/join/host_rally.gd")
const Map := preload("res://scripts/race/race_map.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const PARTY_SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1280, 800),
	Vector2i(956, 440)]
## The readability standard's floor for a child's button: 5% of the height.
const TEXT_SHARE := 0.05


func _hosting(size := Vector2i(1280, 800)) -> void:
	await open_host(size)
	host.rally.race_file = FakeRaceFile.new()


## Phones joined, and the page told of them.
func _phones(count: int) -> void:
	for i in count:
		player()
	tick(TICK_MS)
	await settle()


func _button() -> Button:
	return host.rally.button


## A remote's OK on whatever holds the focus.
func _ok() -> void:
	var vp := page.get_viewport()
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "ui_accept"
		event.pressed = down
		vp.push_input(event)
	await settle()


## A finger or mouse on the middle of a control.
func _tap(at: Control) -> void:
	var vp := page.get_viewport()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at.get_global_rect().get_center()
		event.global_position = event.position
		vp.push_input(event)
	await settle()


func _race_messages(client: Client) -> Array[Message]:
	var out: Array[Message] = []
	for text in client.messages:
		var message := Codec.decode(text.to_utf8_buffer()).message
		if message != null and message.type == Message.RACE:
			out.append(message)
	return out


## The race run to its end by its own rules (the hard stop at the latest), then one picture. From here on it is a race of
## one lap: what follows is the same after one as after five.
func _finish() -> void:
	host.rally.race.session.sim.settings.laps = 1
	for i in 20000:
		if host.rally.race.session.race_over():
			break
		host.rally.race.session.run_for(0.25)
	tick(PICTURE_MS)
	await settle()


func _card_button(text: String) -> Button:
	return host.rally.hud.card.find_child(text, true, false) as Button


func test_the_button_needs_a_phone() -> void:
	await _hosting()
	check(not _button().is_visible_in_tree(), "no button with no phone")
	await _phones(1)
	check(_button().is_visible_in_tree(), "button with one phone")
	eq(_button().text, "Rally", "its only word")
	eq(page.get_viewport().gui_get_focus_owner(), _button() as Control, "OK on the remote is on it")
	clients[0].socket.close()
	check(until(func() -> bool: return server.connection_of(1) == -1), "gone")
	tick(TICK_MS)
	await settle()
	check(not _button().is_visible_in_tree(), "gone with the phone")
	eq(page.get_viewport().gui_get_focus_owner(), page.back_button as Control, "focus back on Back")


func test_ok_starts_a_race_for_one_phone_with_three_computer_cars() -> void:
	await _hosting()
	await _phones(1)
	await _ok()
	check(host.rally.racing(), "racing")
	check(host.rally.view != null and host.rally.view.is_inside_tree(), "race view shown")
	check(host.rally.hud != null and host.rally.hud.is_visible_in_tree(), "overlay shown")
	eq(host.rally.race.session.players.size(), 1, "one player")
	eq(host.rally.race.session.sim.cars.size(), 4, "cars")
	eq(host.rally.view.cars.size(), 4, "cars drawn")
	check(not host.view.is_visible_in_tree(), "host page gone")
	check(not page.back_button.is_visible_in_tree(), "the page's Back gone")
	check(not _button().is_visible_in_tree(), "button gone")


func test_a_tap_starts_a_race_of_the_phones_alone() -> void:
	await _hosting()
	await _phones(2)
	await _tap(_button())
	check(host.rally.racing(), "racing")
	eq(host.rally.race.session.sim.cars.size(), 2, "no computer cars")


func test_the_race_takes_the_saved_options() -> void:
	await _hosting()
	host.rally.race_file = FakeRaceFile.new('{"car_speed":3.0}')
	await _phones(1)
	await _ok()
	eq(host.rally.race.session.sim.settings.speed, 3.0, "car speed from the file")


func test_a_press_on_the_phone_reaches_the_car_and_the_phone_hears_of_the_race() -> void:
	await _hosting()
	await _phones(2)
	await _ok()
	clients[1].socket.send_text(Codec.encode(Message.input(1, 1.0, 0.0, 0)))
	check(until(func() -> bool: return host.rally.race.session._held.get("s2") == Steer.Kind.RIGHT), "steers right")
	eq(host.rally.race.session._held.get("s1"), Steer.Kind.NONE, "the other car does not")
	check(until(func() -> bool:
		var heard := _race_messages(clients[0])
		return not heard.is_empty() and heard.back().phase == Message.PHASE_COUNT), "phone 1 counts down")


func test_the_pictures_move_the_race_on() -> void:
	await _hosting()
	await _phones(1)
	await _ok()
	var before: float = host.rally.race.session.countdown_left_s()
	for i in 30:
		tick(PICTURE_MS)
	check(host.rally.race.session.countdown_left_s() < before, "count runs")


func test_the_screens_effects_are_told_where_the_ranking_is() -> void:
	await _hosting()
	await _phones(2)
	await _ok()
	await settle()
	tick(PICTURE_MS)
	var covered: Rect2 = host.rally.hud.ranking.covered()
	check(covered.has_area() and host.rally.view.keep_off == covered,
		"kept off %s, the ranking covers %s" % [host.rally.view.keep_off, covered])


func test_back_during_a_race_returns_to_the_host_page_with_the_seats() -> void:
	await _hosting()
	await _phones(2)
	await _ok()
	var view: Node = host.rally.view
	var hud: Node = host.rally.hud
	check(page.go_back(), "the page used the Back")
	await settle()
	check(not host.rally.racing(), "no race screen")
	check(host.rally.race.session == null, "race stopped")
	check(not is_instance_valid(view) and not is_instance_valid(hud), "screen freed")
	check(host.view.is_visible_in_tree(), "host page")
	check(page.back_button.is_visible_in_tree(), "its Back")
	check(_button().is_visible_in_tree(), "Rally offered again")
	eq(taken(), [1, 2] as Array[int], "seats kept")
	eq(server.connection_of(1) != -1 and server.connection_of(2) != -1, true, "still connected")
	check(not page.go_back(), "a second Back is the start page's")


func test_the_remotes_back_in_a_race_stays_in_hosting() -> void:
	var start: StartPage = Start.instantiate()
	start.args = PackedStringArray()
	start.quit_app = func() -> void: pass
	await mount(start, Vector2i(1280, 800))
	check(start.open("join"), "join opened")
	await settle()
	page = start.current
	page.bind_address = LOOPBACK
	page.port = 0
	page.addresses = func() -> PackedStringArray: return PackedStringArray([MADE_UP])
	page.host_button.pressed.emit()
	await settle()
	host = page.host
	host.set_process(false)
	server = host.server
	host.rally.race_file = FakeRaceFile.new()
	await _phones(1)
	await _ok()
	check(host.rally.racing(), "racing")
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	start.get_viewport().push_input(cancel)
	await settle()
	check(start.current == page, "still in Host and join")
	check(not host.rally.racing(), "on the Host page")


func test_places_then_again_keeps_the_seats_and_back_leaves_the_race() -> void:
	await _hosting()
	await _phones(2)
	await _ok()
	await _finish()
	check(host.rally.hud.card.is_visible_in_tree(), "places shown")
	var first: RefCounted = host.rally.race.session
	eq(page.get_viewport().gui_get_focus_owner(), _card_button("Again") as Control, "Again chosen")
	await _ok()
	check(host.rally.race.session != first, "a new race")
	eq(host.rally.race.session.players.size(), 2, "both phones race again")
	check(not host.rally.hud.card.is_visible_in_tree(), "card closed")
	await _finish()
	await _tap(_card_button("Back"))
	check(not host.rally.racing(), "Host page")
	check(host.rally.race.session == null, "race stopped")
	eq(taken(), [1, 2] as Array[int], "seats kept")


## Changed Dec 22 (D1): Again used to do nothing with no phone; now it is greyed out and Back has the focus.
func test_the_rankings_face_laughs_while_its_driver_gains() -> void:
	await _hosting()
	await _phones(1)
	await _ok()
	var row := host.rally.hud.ranking.rows[1]
	var plain := row.face.texture
	host.rally.view.reaction_of(row.car).show(preload("res://scripts/race/race_driver_state.gd").Kind.GAIN)
	host.rally.step(PICTURE_MS)
	check(row.face.texture != plain, "the second row's face stayed plain through its driver's gain")


func test_again_with_no_phone_left_is_greyed_and_back_has_the_focus() -> void:
	await _hosting()
	await _phones(1)
	await _ok()
	await _finish()
	var first: RefCounted = host.rally.race.session
	clients[0].socket.close()
	check(until(func() -> bool: return server.connection_of(1) == -1), "gone")
	tick(TICK_MS)
	await settle()
	check(_card_button("Again").disabled, "Again greyed out")
	eq(page.get_viewport().gui_get_focus_owner(), _card_button("Back") as Control, "Back has the focus")
	check(host.rally.race.session == first, "same race")
	check(host.rally.hud.card.is_visible_in_tree(), "places stay")


## D1: when a phone comes back, Again works again and gets the focus back.
func test_again_comes_back_with_a_phone_and_takes_the_focus() -> void:
	await _hosting()
	await _phones(1)
	await _ok()
	await _finish()
	var first: RefCounted = host.rally.race.session
	clients[0].socket.close()
	check(until(func() -> bool: return server.connection_of(1) == -1), "gone")
	tick(TICK_MS)
	await settle()
	await _phones(1)
	check(not _card_button("Again").disabled, "Again works with a phone")
	eq(page.get_viewport().gui_get_focus_owner(), _card_button("Again") as Control, "Again has the focus")
	await _ok()
	check(host.rally.race.session != first, "a new race")


func test_leaving_the_tree_in_a_race_closes_everything() -> void:
	await _hosting()
	await _phones(1)
	await _ok()
	var rally: HostRally = host.rally
	var view: Node = host.rally.view
	var port := server.port()
	page.get_parent().remove_child(page)
	for sent: Signal in [server.player_joined, server.player_gone, server.player_input]:
		for connection: Dictionary in sent.get_connections():
			var to: Callable = connection.callable
			check(to.get_object() != rally, "%s still calls the rally" % sent.get_name())
	check(rally.race.session == null, "race stopped")
	await settle()
	check(not is_instance_valid(view), "view freed")
	check(port_is_free(port), "port free")
	page.free()


func _corner() -> Button:
	return page.find_child("BackFromRace", true, false) as Button


func _corner_shown() -> bool:
	return _corner() != null and _corner().is_visible_in_tree()


func _racing_host(touch: bool, size := Vector2i(1280, 800), safe: Variant = null) -> void:
	await _hosting(size)
	host.rally.has_touch = func() -> bool: return touch
	if safe != null:
		page.safe = safe
		page._lay_out()
	await _phones(1)
	await _ok()


func _check_corner(area: Rect2, at: String) -> void:
	check(_corner_shown(), "a Back " + at)
	if not _corner_shown():
		return
	var back := _corner().get_global_rect()
	eq(_corner().text, "Back", "the solo race's word")
	check(back.size.x >= 48.0 and back.size.y >= 48.0, "big enough to hit, %s %s" % [back, at])
	check(area.encloses(back), "inside the safe area, %s %s" % [back, at])
	check(back.get_center().x > area.get_center().x and back.get_center().y < area.get_center().y, "top right " + at)
	# The default track is loop_b, which leaves no room for Back over the ranking: it stands beside it, ending 0.44 of the
	# height in from the right.
	check(absf(area.end.x - back.end.x - area.size.y * 0.44) <= 1.0, "beside the ranking, %s %s" % [back, at])
	var hud := host.rally.hud
	var parts: Array[Control] = [hud.count_chip, hud.call_chip]
	parts.append_array(hud.ranking.parts())
	for part: Control in parts:
		if part.visible:
			check(not part.get_global_rect().intersects(back), "Back clear of %s %s" % [part.name, at])


func test_a_touch_host_has_a_corner_back_in_the_count_the_race_and_the_clock() -> void:
	for size: Vector2i in PARTY_SIZES:
		var inset := Rect2(60, 24, size.x - 120, size.y - 48)
		for safe: Variant in [null, inset]:
			await _racing_host(true, size, safe)
			var area: Rect2 = Rect2(Vector2.ZERO, Vector2(size)) if safe == null else inset
			var at := "at %s safe %s" % [size, area]
			_check_corner(area, at + " in the count")
			host.rally.race.session.run_for(host.rally.race.session.countdown_left_s() + 0.5)
			tick(PICTURE_MS)
			await settle()
			_check_corner(area, at + " in the race")
			unmount()
			clients.clear()


func test_a_press_on_the_corner_back_leaves_the_race() -> void:
	await _racing_host(true)
	check(_corner_shown(), "a Back")
	if not _corner_shown():
		return
	await _tap(_corner())
	check(not host.rally.racing(), "on the Host page")
	check(host.rally.race.session == null, "race stopped")
	check(not _corner_shown(), "gone with the race")
	check(_button().is_visible_in_tree(), "Rally offered again")


func test_the_places_card_has_the_only_back_and_again_brings_the_corner_back() -> void:
	await _racing_host(true)
	await _finish()
	check(not _corner_shown(), "no second Back on the places")
	await _ok()
	check(_corner_shown(), "back in the new race")


## The point on the ground, in the board's tiles, that shows at `at` on the race screen.
func _tile_under(at: Vector2) -> Vector2:
	var camera := host.rally.view.camera
	var from := camera.project_ray_origin(at)
	var way := camera.project_ray_normal(at)
	var ground := from - way * (from.y / way.y)
	var board := Vector2(host.rally.race.session.sim.track.board_tiles)
	return Vector2(ground.x, ground.z) / Map.UNITS_PER_TILE + board * 0.5


func test_the_race_screens_ranking_gives_way_to_a_car_behind_it() -> void:
	await _racing_host(false)
	var row: Control = host.rally.hud.ranking.rows[3]
	var spot := _tile_under(row.get_global_rect().get_center())
	var cars := host.rally.race.session.sim.cars
	for i in 4:
		var car: RallyCar = cars.values()[0]
		car.x = spot.x
		car.y = spot.y
		tick(PICTURE_MS * 4)
		await settle()
	check(row.modulate.a < 0.5, "the row over a car is %.2f" % row.modulate.a)


func test_a_host_without_a_touch_screen_has_no_corner_back() -> void:
	await _racing_host(false)
	check(host.rally.racing(), "racing")
	check(not _corner_shown(), "no Back without a touch screen")


## A TV reports a touch screen, as every Android device does, and has no finger for it.
func test_a_tv_host_has_no_corner_back_and_the_remotes_back_leaves() -> void:
	await _hosting()
	host.rally.has_touch = func() -> bool: return true
	host.rally.is_tv = func() -> bool: return true
	await _phones(1)
	await _ok()
	check(host.rally.racing(), "racing")
	check(not _corner_shown(), "no Back for a finger on a TV")
	check(host.rally.go_back(), "the remote's Back is used")
	check(not host.rally.racing(), "and leaves the race")


func test_the_button_reads_and_covers_nothing_at_four_sizes() -> void:
	for size: Vector2i in PARTY_SIZES:
		for count: int in [1, 8]:
			await open_host(size, ["192.168.200.254"])
			for client in clients:
				client.socket.close(-1)
			clients.clear()
			await _phones(count)
			var at := "%s with %d phones" % [size, count]
			check(_button().is_visible_in_tree(), "button at " + at)
			var px := _button().get_theme_font_size("font_size")
			check(px >= size.y * TEXT_SHARE, "%d px text at %s" % [px, at])
			eq(Readability.check(page, Vector2(size)).faults, [] as Array[String], "faults at " + at)
			var shown: Array[Control] = []
			for node in page.find_children("*", "Control", true, false):
				var c := node as Control
				if (c is Label or c is Button or c.name.begins_with("Seat")) and c.is_visible_in_tree():
					shown.append(c)
			for c in shown:
				if c != _button() and c.get_parent() != _button():
					check(not c.get_global_rect().intersects(_button().get_global_rect()),
						"Rally covers %s at %s" % [c.name, at])
			unmount()
