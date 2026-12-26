## The title in its new layout: the name on top, every way in in one row at the bottom with the main one largest, the
## two small buttons in the top corners; the filling button, hidden buttons, the remote's way and a press made ahead.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Title := preload("res://scripts/party/screens/title_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Style := preload("res://scripts/style.gd")

## The six screens of the brief with their safe areas: 956x440 loses 62 px at both sides and 21 at the bottom.
const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(640, 356), Rect2(0, 0, 640, 356)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
	[Vector2i(2560, 1600), Rect2(0, 0, 2560, 1600)],
]
## Per kind of device: the row from left to right.
const ROWS: Array = [
	[Page.Kind.PHONE, ["Play", "Join", "Host"], "Join"],
	[Page.Kind.BIG, ["Join", "Host", "Play"], "Host"],
	[Page.Kind.TV, ["Host"], "Host"],
]
## The orange of the loading screen's bar.
const ORANGE := Color("e4572e")

var _asked: Array[StringName] = []


func _page(kind: Page.Kind, screen: Array = SCREENS[1], ahead := &"") -> Page:
	var page: Page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = screen[1]
	page.chosen_ahead = ahead
	_asked.clear()
	page.asked.connect(func(choice: StringName) -> void: _asked.append(choice))
	await mount(page, screen[0])
	# A TV opens in the lobby; its title is one Back away.
	if kind == Page.Kind.TV:
		page.go_back()
		await settle()
	return page


func _button(page: Page, name: String) -> Button:
	return page.title.find_child(name, true, false) as Button


func test_the_row_is_at_the_bottom_with_the_main_one_largest_and_in_the_middle() -> void:
	for row: Array in ROWS:
		for screen: Array in SCREENS:
			var safe: Rect2 = screen[1]
			var page := await _page(row[0], screen)
			var at := "kind %d at %s" % [row[0], screen[0]]
			var main := _button(page, row[2])
			var main_box := main.get_global_rect()
			check(main_box.is_equal_approx(Parts.main_rect(safe)), "main %s not the shared rectangle %s" % [main_box, at])
			var last_end := -INF
			for name: String in row[1]:
				var box := _button(page, name).get_global_rect()
				check(absf(box.get_center().y - main_box.get_center().y) < 1.0, "%s not in the row %s" % [name, at])
				check(box.position.x > last_end, "%s not right of the one before %s" % [name, at])
				last_end = box.end.x
				check(box.position.y >= Title.buttons_top(safe) - 0.5, "%s over buttons_top %s" % [name, at])
				if name != row[2]:
					check(box.get_area() < main_box.get_area(), "%s as big as the main one %s" % [name, at])
					# Today's small button was 0.3 of the width by 0.14 of the height, never under 48 px.
					var today := safe.size.x * 0.3 * maxf(safe.size.y * 0.14, 48.0)
					check(box.get_area() >= today, "%s smaller to touch than before %s" % [name, at])
					check(box.size.y >= maxf(safe.size.y * 0.14, 48.0) - 0.5, "%s lower than before %s" % [name, at])
			unmount()


func test_the_name_is_large_at_the_top_and_nothing_is_covered_or_clipped() -> void:
	for row: Array in ROWS:
		for screen: Array in SCREENS:
			var size: Vector2i = screen[0]
			var safe: Rect2 = screen[1]
			var page := await _page(row[0], screen)
			var at := "kind %d at %s" % [row[0], size]
			var want := Title.name_rect(safe)
			# 14 % of the screen's height at the least, in the top third.
			check(want.size.y >= size.y * 0.14, "name %.1f px high %s" % [want.size.y, at])
			check(want.end.y <= safe.position.y + safe.size.y / 3.0, "name not at the top %s" % at)
			# The name and the crown after it are centered together.
			var both := want.get_center().x + safe.size.y * Title.CROWN_ROOM / 2.0
			check(absf(both - safe.get_center().x) < 1.0, "name and crown not centered %s" % at)
			check(page.title.name_sign.get_global_rect().is_equal_approx(want), "the sign is not on name_rect " + at)
			var boxes: Array[Rect2] = [want]
			var names: Array[String] = ["the name", "Settings", "TestPages"]
			for name: String in row[1]:
				names.append(name)
			for name: String in names.slice(1):
				var b := _button(page, name)
				boxes.append(b.get_global_rect())
				check(b.get_combined_minimum_size().x <= b.size.x + 0.5, "%s words wider than it %s" % [name, at])
				check(b.get_combined_minimum_size().y <= b.size.y + 0.5, "%s words higher than it %s" % [name, at])
				check(b.size.y >= 48.0, "%s under a finger's height %s" % [name, at])
			for i in boxes.size():
				check(safe.grow(0.5).encloses(boxes[i]), "%s outside the safe area %s" % [names[i], at])
				for j in range(i + 1, boxes.size()):
					check(not boxes[i].intersects(boxes[j]), "%s runs into %s %s" % [names[i], names[j], at])
			check(_button(page, "Settings").get_global_rect().end.x < safe.get_center().x, "Settings not left " + at)
			check(_button(page, "TestPages").position.x > safe.get_center().x, "Test pages not right " + at)
			unmount()


func test_the_words_are_as_large_as_a_six_year_old_needs() -> void:
	for row: Array in ROWS:
		for screen: Array in SCREENS:
			var size: Vector2i = screen[0]
			var safe: Rect2 = screen[1]
			var page := await _page(row[0], screen)
			for name: String in row[1]:
				var px := _button(page, name).get_theme_font_size("font_size")
				# Today's sizes: 0.08 of the safe height for the main words, 0.065 for the others.
				var floor_px := int(safe.size.y * 0.065)
				if name == row[2]:
					floor_px = maxi(int(safe.size.y * 0.08), ceili(size.y * 0.06))
				check(px >= floor_px, "%s %d px, floor %d, kind %d at %s" % [name, px, floor_px, row[0], size])
			unmount()


func test_the_flat_faces_and_the_plain_name_are_gone() -> void:
	var page := await _page(Page.Kind.PHONE)
	eq(page.title.find_children("Face*", "", true, false).size(), 0, "faces")
	eq(page.title.find_children("*", "Label", true, false).size(), 0, "labels")


## The WCAG contrast of two opaque colors.
func _contrast(a: Color, b: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	var lum := func(c: Color) -> float: return 0.2126 * f.call(c.r) + 0.7152 * f.call(c.g) + 0.0722 * f.call(c.b)
	var x: float = lum.call(a)
	var y: float = lum.call(b)
	return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)


## The fill of a button that shows one; null else.
func _fill_of(b: Button) -> Control:
	var fill := b.find_child("Fill", true, false) as Control
	return fill if fill != null and fill.is_visible_in_tree() and not fill.is_queued_for_deletion() else null


func _check_filled(b: Button, share: float, at: String) -> void:
	var fill := _fill_of(b)
	check(fill != null, "no fill " + at)
	if fill == null:
		return
	check(b.button_pressed, "not held down " + at)
	check(fill.clip_contents, "the fill is not cut at its share " + at)
	var back := fill.get_child(0) as Panel
	var words := fill.get_child(1) as Label
	# It starts at the left and its width is the share of the room between the frames.
	var inset := fill.position.x
	check(absf(fill.size.x - (b.size.x - 2.0 * inset) * share) < 1.0, "width %.1f %s" % [fill.size.x, at])
	check(inset >= 0.0 and inset < b.size.x * 0.1, "starts at %.1f %s" % [inset, at])
	var box := back.get_theme_stylebox("panel") as StyleBoxFlat
	eq(box.bg_color, ORANGE, "the bar's orange " + at)
	eq(words.text, b.text, "the same words " + at)
	check(words.get_global_rect().get_center().distance_to(b.get_global_rect().get_center()) < 1.0,
		"words not over the button's words " + at)
	eq(words.get_theme_font_size("font_size"), b.get_theme_font_size("font_size"), "the same size " + at)
	check(_contrast(words.get_theme_color("font_color"), ORANGE) >= 4.5, "words on orange " + at)
	var under := (b.get_theme_stylebox("pressed") as StyleBoxFlat).bg_color
	check(_contrast(b.get_theme_color("font_pressed_color"), under) >= 4.5, "words beside the orange " + at)


func test_a_pressed_button_stays_down_and_fills_from_the_left() -> void:
	var page := await _page(Page.Kind.PHONE)
	for name: String in ["Join", "Play"]:
		var choice := StringName(name.to_lower())
		page.title.fill(choice, 0.5)
		_check_filled(_button(page, name), 0.5, name + " half")
		page.title.fill(choice, 1.0)
		_check_filled(_button(page, name), 1.0, name + " full")
		for other: String in ["Join", "Play", "Host", "Settings", "TestPages"]:
			if other != name:
				check(_fill_of(_button(page, other)) == null, "%s filled too, with %s" % [other, name])
				check(not _button(page, other).button_pressed, "%s held down, with %s" % [other, name])


## The start calls these two by these names while it reads; they fill as the ways in do.
func test_the_corner_buttons_fill_too() -> void:
	var page := await _page(Page.Kind.PHONE)
	for pair: Array in [[&"settings", "Settings"], [&"test_pages", "TestPages"]]:
		page.title.fill(pair[0], 0.5)
		_check_filled(_button(page, pair[1]), 0.5, str(pair[1]))
		eq(page.title.name_sign.get_parent(), page.title, "the name is the title's own child")


func test_an_empty_choice_takes_the_filling_away() -> void:
	var page := await _page(Page.Kind.PHONE)
	page.title.fill(&"host", 0.7)
	check(_fill_of(_button(page, "Host")) != null, "filled first")
	page.title.fill(&"", 0.0)
	check(_fill_of(_button(page, "Host")) == null, "still filled")
	check(not _button(page, "Host").button_pressed, "still held down")


func test_the_filling_follows_a_new_size() -> void:
	var page := await _page(Page.Kind.PHONE)
	page.title.fill(&"join", 0.5)
	page.safe = Rect2(0, 0, 1280, 800)
	(page.get_parent() as SubViewport).size = Vector2i(1280, 800)
	await settle()
	_check_filled(_button(page, "Join"), 0.5, "after a new size")


func test_hidden_buttons_are_not_seen_focused_or_pressed() -> void:
	var page := await _page(Page.Kind.PHONE)
	page.title.show_buttons(false)
	await settle()
	for name: String in ["Join", "Play", "Host", "Settings", "TestPages"]:
		check(not _button(page, name).is_visible_in_tree(), name + " seen")
	check(page.get_viewport().gui_get_focus_owner() == null, "a hidden button has the focus")
	past_fresh(page)
	var at := _button(page, "Join").get_global_rect().get_center()
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()
	eq(_asked, [] as Array[StringName], "pressed")
	page.title.show_buttons(true)
	await settle()
	check(_button(page, "Settings").is_visible_in_tree(), "back")
	eq(page.get_viewport().gui_get_focus_owner(), page.title.main, "the main one has the focus again")


func test_buttons_hidden_before_settings_is_added_stay_hidden() -> void:
	var title := Title.new()
	title.build(&"host", [] as Array[StringName])
	await mount(title, Vector2i(844, 390))
	title.show_buttons(false)
	check(not title.add_settings().visible, "Settings came up on its own")


## The button the arrow leads to from this one.
func _toward(b: Button, side: Side) -> String:
	return str(b.get_node(b.get_focus_neighbor(side)).name)


func test_every_button_is_reached_by_the_arrows_and_the_edges_stop() -> void:
	for row: Array in ROWS:
		var page := await _page(row[0])
		var at := "kind %d" % row[0]
		eq(str(page.get_viewport().gui_get_focus_owner().name), row[2], "focus at the start " + at)
		var names: Array = row[1]
		eq(_toward(_button(page, names[0]), SIDE_LEFT), names[0], "left edge " + at)
		eq(_toward(_button(page, names[-1]), SIDE_RIGHT), names[-1], "right edge " + at)
		for i in names.size():
			eq(_toward(_button(page, names[i]), SIDE_BOTTOM), names[i], "bottom edge " + at)
			if i + 1 < names.size():
				eq(_toward(_button(page, names[i]), SIDE_RIGHT), names[i + 1], "right of %s %s" % [names[i], at])
				eq(_toward(_button(page, names[i + 1]), SIDE_LEFT), names[i], "left of %s %s" % [names[i + 1], at])
		eq(_toward(_button(page, "Settings"), SIDE_LEFT), "Settings", "corner's left edge " + at)
		eq(_toward(_button(page, "Settings"), SIDE_TOP), "Settings", "corner's top edge " + at)
		eq(_toward(_button(page, "TestPages"), SIDE_RIGHT), "TestPages", "corner's right edge " + at)
		eq(_toward(_button(page, "Settings"), SIDE_RIGHT), "TestPages", "between the corners " + at)
		var reached: Array[String] = [str(row[2])]
		var i := 0
		while i < reached.size():
			for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				var to := _toward(_button(page, reached[i]), side)
				if not reached.has(to):
					reached.append(to)
			i += 1
		eq(reached.size(), names.size() + 2, "all reached %s: %s" % [at, reached])
		unmount()


func test_a_press_made_before_the_page_acts_once() -> void:
	for choice: StringName in [&"play", &"host", &"join"]:
		var page := await _page(Page.Kind.PHONE, SCREENS[1], choice)
		await settle()
		eq(_asked, [choice] as Array[StringName], "asked for " + choice)
		eq(page.chosen_ahead, &"", "used up")
		check(not page.title.visible, "the title is left, " + choice)
		unmount()


func test_settings_pressed_before_the_page_opens_them() -> void:
	var page := await _page(Page.Kind.PHONE, SCREENS[1], &"settings")
	check(page.settings.page != null and page.settings.page.is_visible_in_tree(), "Settings open")
	eq(_asked, [] as Array[StringName], "no way in asked")


func test_test_pages_pressed_before_the_page_asks_back_once() -> void:
	var page: Page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.PHONE
	page.chosen_ahead = &"test_pages"
	var backs := [0]
	page.back_requested.connect(func() -> void: backs[0] += 1)
	await mount(page, Vector2i(844, 390))
	eq(backs[0], 1, "asked for the test pages")


func test_a_tv_takes_no_press_made_before_the_page() -> void:
	var page: Page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.TV
	page.chosen_ahead = &"play"
	_asked.clear()
	page.asked.connect(func(choice: StringName) -> void: _asked.append(choice))
	await mount(page, Vector2i(1920, 1080))
	eq(_asked, [&"host"] as Array[StringName], "a TV hosts")
