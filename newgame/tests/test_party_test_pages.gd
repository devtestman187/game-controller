## Where "Test pages" stands: on an iPhone in the title's Settings, where a child does not tap it by chance, and on
## every other device on the title. Its way there and back, by finger and by arrows, also pressed while the game loads.
extends "res://tests/title_front_case.gd"

const Readability := preload("res://tests/readability.gd")
const Device := preload("res://scripts/device.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")

## The four usual sizes with their safe areas, an iPhone 13's own (47 px at both sides, 21 at the foot: 844 - 94 = 750,
## 390 - 21 = 369), an old small iPhone's, which has none, and the narrowest iPad.
const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(844, 390), Rect2(47, 0, 750, 369)],
	[Vector2i(667, 375), Rect2(0, 0, 667, 375)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
	[Vector2i(1024, 768), Rect2(0, 0, 1024, 768)],
]
## The brief's least size of the entry, and the least gap to any other button: a finger that misses one by this much
## still does not hit the other.
const LEAST_PX := 56.0
const LEAST_GAP_PX := 14.0
const SIDES: Array[Side] = [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]

var _real: Callable = Device.test_pages_in_settings


func unmount() -> void:
	super()
	Device.test_pages_in_settings = _real


func _on_iphone(yes: bool) -> void:
	Device.test_pages_in_settings = func() -> bool: return yes


## A party page with every picture switch on offer, so that Settings is as full as it gets.
func _party(iphone: bool, kind := Page.Kind.PHONE, screen: Array = SCREENS[1], ahead := &"") -> Page:
	_on_iphone(iphone)
	var page: Page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = screen[1]
	page.chosen_ahead = ahead
	page.graphics = Graphics.new(FakeGraphics.new(""), func() -> float: return 120.0, Graphics.Kind.MOBILE,
		FakeGpu.new("metal", "mobile", true))
	page.has_touch = func() -> bool: return kind != Page.Kind.TV
	await mount(page, screen[0])
	# A TV opens in the lobby; its title is one Back away.
	if kind == Page.Kind.TV:
		page.go_back()
		await settle()
	return page


func _open_settings(page: Page) -> void:
	page.title.settings.pressed.emit()
	await settle()


func _seen(on: Node, name: String) -> Button:
	for node: Node in on.find_children(name, "Button", true, false):
		if (node as Button).is_visible_in_tree():
			return node as Button
	return null


func _buttons(on: Node) -> Dictionary[String, Rect2]:
	var out: Dictionary[String, Rect2] = {}
	for node: Node in on.find_children("*", "Button", true, false):
		if (node as Button).is_visible_in_tree():
			out[str(node.name)] = (node as Button).get_global_rect()
	return out


func _toward(b: Button, side: Side) -> String:
	return str(b.get_node(b.get_focus_neighbor(side)).name)


## Every button the arrows lead to from this one.
func _reached(on: Node, from: String) -> Array[String]:
	var out: Array[String] = [from]
	var i := 0
	while i < out.size():
		for side in SIDES:
			var to := _toward(_seen(on, out[i]), side)
			if not out.has(to):
				out.append(to)
		i += 1
	return out


func test_it_stands_in_settings_on_an_iphone_and_on_the_title_elsewhere() -> void:
	for iphone: bool in [true, false]:
		for kind: Page.Kind in [Page.Kind.PHONE, Page.Kind.BIG, Page.Kind.TV]:
			var page := await _party(iphone, kind)
			var at := "iPhone %s, kind %d" % [iphone, kind]
			eq(_seen(page, "TestPages") != null, not iphone, "on the title, " + at)
			await _open_settings(page)
			check(page.settings.page != null, "Settings is open, " + at)
			var there := _seen(page, "TestPages")
			eq(there != null, iphone, "in Settings, " + at)
			if there != null:
				eq(there.text, "Test pages", "the same words, " + at)
			unmount()


func test_this_pc_is_no_iphone() -> void:
	eq(Device.test_pages_in_settings.call(), false, "only iOS moves it")


## It closes the party's page, so over an open party it would send everybody home.
func test_settings_over_a_lobby_does_not_offer_it() -> void:
	var page := await _party(true, Page.Kind.BIG)
	page.title.main.pressed.emit()
	await settle()
	check(page.lobby != null, "a lobby")
	page.settings.open_over(page.lobby, page.lobby.focus_settings)
	await settle()
	check(page.settings.page != null, "Settings is open over it")
	check(_seen(page, "TestPages") == null, "offered over a party")


func test_the_title_without_it_walks_by_arrows_and_stops_at_its_edges() -> void:
	for kind: Page.Kind in [Page.Kind.PHONE, Page.Kind.BIG, Page.Kind.TV]:
		var page := await _party(true, kind)
		var main := str(page.title.main.name)
		var want := 2 if kind == Page.Kind.TV else 4
		eq(_reached(page.title, main).size(), want, "the ways in and Settings, kind %d" % kind)
		var corner := page.title.settings
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT]:
			eq(_toward(corner, side), "Settings", "the corner's side %d, kind %d" % [side, kind])
		eq(_toward(page.title.main, SIDE_TOP), "Settings", "up from the main button, kind %d" % kind)
		eq(str(corner.get_node(corner.focus_previous).name), str(page.title.main.name) if want == 2 else
			("Host" if kind == Page.Kind.PHONE else "Play"), "Tab goes round, kind %d" % kind)
		unmount()


func test_in_settings_the_arrows_reach_it_only_on_purpose() -> void:
	var page := await _party(true)
	await _open_settings(page)
	var entry := _seen(page, "TestPages")
	check(entry != null, "no entry")
	if entry == null:
		return
	eq(str(page.get_viewport().gui_get_focus_owner().name), "name_0", "the focus starts on the name")
	eq(_reached(page, "name_0").size(), _buttons(page).size(), "every button is reached")
	# Right of Back is Sound, as on every other device; the entry is one step back from there.
	eq(_toward(_seen(page, "Back"), SIDE_RIGHT), "Sound", "right of Back")
	eq(_toward(_seen(page, "Sound"), SIDE_LEFT), "TestPages", "left of Sound")
	eq(_toward(entry, SIDE_LEFT), "Back", "left of it")
	eq(_toward(entry, SIDE_RIGHT), "Sound", "right of it")
	eq(_toward(entry, SIDE_TOP), "TestPages", "the top edge")
	# Tab comes to it last, before it starts over at Back.
	eq(str(entry.get_node(entry.focus_next).name), "Back", "Tab after it")


## The TV app has it in Settings too: a remote gets there from the first focus and away again.
func test_on_a_tv_a_remote_reaches_it_in_settings_and_leaves_it() -> void:
	var page := await _party(true, Page.Kind.TV, SCREENS[5])
	await _open_settings(page)
	var start := str(page.get_viewport().gui_get_focus_owner().name)
	check(_reached(page, start).has("TestPages"), "not reached from " + start)
	var entry := _seen(page, "TestPages")
	if entry != null:
		check(_reached(page, "TestPages").has(start), "no way back to " + start)


func test_it_is_large_enough_and_apart_and_moves_nothing_at_the_usual_sizes() -> void:
	for screen: Array in SCREENS:
		for kind: Page.Kind in [Page.Kind.PHONE, Page.Kind.BIG]:
			var at := "%s safe %s kind %d" % [screen[0], screen[1], kind]
			var page := await _party(false, kind, screen)
			await _open_settings(page)
			var before := _buttons(page)
			unmount()
			page = await _party(true, kind, screen)
			await _open_settings(page)
			_check_entry(page, before, screen, at)
			unmount()


func _check_entry(page: Page, before: Dictionary[String, Rect2], screen: Array, at: String) -> void:
	var after := _buttons(page)
	var entry := _seen(page, "TestPages")
	check(entry != null, "no entry at " + at)
	if entry == null:
		return
	var box := entry.get_global_rect()
	after.erase("TestPages")
	eq(after, before, "every other button as it was at " + at)
	check(box.size.x >= LEAST_PX and box.size.y >= LEAST_PX, "only %s at %s" % [box.size, at])
	var safe: Rect2 = screen[1]
	check(safe.encloses(box),"%s outside the safe area at %s" % [box, at])
	for name: String in after:
		# The row under it is as near as it is to the corner buttons; sideways it stands well apart.
		var gap := LEAST_GAP_PX if name in ["Back", "Sound"] else 2.0
		check(not box.grow(gap).intersects(after[name]), "%s nearer than %s px at %s" % [name, gap, at])
	var title := page.settings.page.get_node("Title") as Label
	check(not box.intersects(title.get_global_rect()), "over the page's name at " + at)
	var wide := entry.get_theme_font("font").get_string_size(entry.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		entry.get_theme_font_size("font_size")).x
	check((box.size.x - wide) / 2.0 >= box.size.x * 0.04, "its words touch its sides at " + at)
	eq(Readability.check(page, Vector2(screen[0])).faults, [] as Array[String], "readability at " + at)


func test_pressed_on_an_iphone_it_shows_the_test_pages_and_back_leads_to_the_title() -> void:
	_on_iphone(true)
	var page := await app(TitleFront.Kind.PHONE)
	check(page.front != null, "a title in front")
	if page.front == null:
		return
	check(button(page, "TestPages") == null, "the title that loads has it")
	# A press while the game still loads is kept, and Settings opens with the entry.
	touch(button(page, "Settings"), true)
	touch(button(page, "Settings"), false)
	let_in()
	await until(func() -> bool: return not parties.is_empty())
	await settle()
	var entry := _seen(page, "TestPages")
	check(entry != null, "Settings has it")
	if entry == null:
		return
	# The games' effects are drawn under a paper first, and that takes the presses.
	await until(func() -> bool: return page.get_node_or_null("UnderPaper") == null)
	past_fresh(page.current)
	touch(entry, true)
	touch(entry, false)
	await settle()
	eq(page.current, null, "the party's page closed")
	check(page.buttons[0].is_visible_in_tree(), "the test pages")
	page.go_back()
	await settle()
	var again := page.current as Page
	check(again != null and again.title.is_visible_in_tree(), "Back leads to the title")
	eq(quits, 0, "and not out of the app")


func test_a_press_handed_over_for_a_button_the_title_has_not_does_nothing() -> void:
	var page := await _party(true, Page.Kind.PHONE, SCREENS[1], &"test_pages")
	check(page.title.is_visible_in_tree(), "the title stays")
	eq(page.settings.page, null, "nothing opened")
	page.title.fill(&"test_pages", 0.5)
	check(page.title.find_child("Fill", true, false) == null, "nothing fills")
