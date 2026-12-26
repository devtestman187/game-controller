## The party's first page: the title on a phone, a TV and any other screen. The words are the approved ones plus "Test
## pages"; the game's name is a drawn sign, no text; the main button is bottom center in one row with the others; each choice is asked for by its button; the trial pages sit behind one
## button and Back goes one step.
extends "res://tests/case.gd"

const Readability := preload("res://tests/readability.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const Start := preload("res://scripts/start.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")

## The four screens of the brief, each with its safe area: 956x440 loses 62 px at both sides and 21 at the bottom
## (956 - 124 = 832, 440 - 21 = 419).
const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
const BUTTONS: Array[String] = ["Join", "Play", "Host", "TestPages", "Settings"]
## Per kind of device: the words it shows, in name order, and the button that is the main one.
const KINDS: Array = [
	[Page.Kind.PHONE, ["Host a party", "Join a party", "Play here", "Settings", "Test pages"], "Join"],
	[Page.Kind.BIG, ["Host a party", "Join a party", "Play here", "Settings", "Test pages"], "Host"],
	[Page.Kind.TV, ["Host a party", "Settings", "Test pages"], "Host"],
]

## What the last page asked for, in order.
var _asked: Array[StringName] = []


func _page(kind: Page.Kind, size := Vector2i(844, 390), safe: Variant = null) -> Page:
	var page: Page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = safe
	_asked.clear()
	page.asked.connect(func(choice: StringName) -> void: _asked.append(choice))
	await mount(page, size)
	# A TV opens in the lobby; its title is one Back away.
	if kind == Page.Kind.TV:
		page.go_back()
		await settle()
	return page


func _start(args: Array, size := Vector2i(844, 390)) -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray(args)
	page.results = SpeedResults.new(FakeResults.new())
	await mount(page, size)
	return page


## The start page as the app's main scene, which is how it opens on a device.
func _app(args: Array) -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray(args)
	page.results = SpeedResults.new(FakeResults.new())
	tree.root.add_child(page)
	tree.current_scene = page
	_mounted.append(page)
	await settle()
	return page


func _button(page: Node, name: String) -> Button:
	var found := page.find_child(name, true, false) as Button
	return found if found != null and found.is_visible_in_tree() else null


func _texts(page: Node) -> Array[String]:
	var out: Array[String] = []
	for node: Node in page.find_children("*", "Control", true, false):
		if (node is Label or node is Button) and (node as Control).is_visible_in_tree():
			out.append(str(node.get("text")))
	out.sort()
	return out


func _focused(page: Control) -> String:
	var held := page.get_viewport().gui_get_focus_owner()
	return str(held.name) if held != null else "(none)"


func _pad(page: Control, button: JoyButton) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func _click(page: Control, at: Vector2) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func _shown(page: Page) -> Array[Control]:
	var out: Array[Control] = []
	for name: String in ["Name"] + BUTTONS:
		var node := page.find_child(name, true, false) as Control
		if node != null and node.is_visible_in_tree():
			out.append(node)
	return out


func test_the_title_reads_and_fits_at_four_screens_on_each_kind_of_device() -> void:
	for kind: Array in KINDS:
		for screen: Array in SCREENS:
			var size: Vector2i = screen[0]
			var safe: Rect2 = screen[1]
			var page := await _page(kind[0], size, safe)
			var at := "kind %d at %s" % [kind[0], size]
			var r: Dictionary = Readability.check(page, Vector2(size))
			eq(r.faults, [] as Array[String], "readability " + at)
			var words: Array = kind[1]
			eq(r.seen, words.size(), "texts seen " + at)
			var shown := _shown(page)
			# The name's sign and the buttons: every text is a button.
			eq(shown.size(), words.size() + 1, "things shown " + at)
			for i in shown.size():
				var box := shown[i].get_global_rect()
				check(safe.grow(0.5).encloses(box), "%s %s outside the safe area %s" % [shown[i].name, box, at])
				check(box.has_area(), "%s has no size %s" % [shown[i].name, at])
				if shown[i] is Button:
					check(box.size.y >= 48.0, "%s %.1f px high %s" % [shown[i].name, box.size.y, at])
				for j in range(i + 1, shown.size()):
					check(not box.intersects(shown[j].get_global_rect()),
						"%s runs into %s %s" % [shown[i].name, shown[j].name, at])
			unmount()


func test_each_kind_of_device_shows_only_its_approved_words() -> void:
	for kind: Array in KINDS:
		var page := await _page(kind[0])
		var words: Array[String] = []
		words.assign(kind[1])
		eq(_texts(page), words, "words of kind %d" % kind[0])
		unmount()


func test_the_main_button_is_bottom_center_and_the_biggest() -> void:
	for kind: Array in KINDS:
		for screen: Array in SCREENS:
			var safe: Rect2 = screen[1]
			var page := await _page(kind[0], screen[0], safe)
			var at := "kind %d at %s" % [kind[0], screen[0]]
			var main := _button(page, kind[2])
			if main == null:
				check(false, "no main button " + at)
				unmount()
				continue
			var box := main.get_global_rect()
			check(absf(box.get_center().x - safe.get_center().x) < 1.0, "%s not centered %s" % [box, at])
			# A control keeps its box in 32-bit floats.
			check(box.is_equal_approx(Parts.main_rect(safe)), "%s is not the shared rectangle %s" % [box, at])
			for name in BUTTONS:
				var other := _button(page, name)
				if other != null and other != main:
					# The ways in share the main one's row; the two small buttons are far above it.
					if name in ["TestPages", "Settings"]:
						check(other.get_global_rect().end.y < box.position.y, "%s not above the main %s" % [name, at])
					else:
						check(absf(other.get_global_rect().get_center().y - box.get_center().y) < 1.0,
							"%s not in the main one's row %s" % [name, at])
					check(other.get_global_rect().get_area() < box.get_area(), "%s as big %s" % [name, at])
			eq(_focused(page), kind[2], "focus starts on the main button " + at)
			unmount()


func test_each_button_asks_for_its_choice() -> void:
	# With a kept name, so that one Back from Join is the title again: a first join goes on by Back instead.
	eq(NameFile.new().keep("Mia"), OK, "a kept name")
	var page := await _page(Page.Kind.PHONE)
	eq(_asked, [] as Array[StringName], "nothing asked at first")
	for step: Array in [["Join", &"join"], ["Play", &"play"], ["Host", &"host"]]:
		var b := _button(page, step[0])
		if b == null:
			check(false, "no button " + step[0])
			continue
		_asked.clear()
		b.pressed.emit()
		eq(_asked, [step[1]] as Array[StringName], "asked by " + step[0])
		# Join and Host leave the title; Back brings it up again.
		page.go_back()


func test_a_tv_asks_to_host_at_once_and_a_phone_does_not() -> void:
	await _page(Page.Kind.TV)
	eq(_asked, [&"host"] as Array[StringName], "a TV goes to the lobby")
	unmount()
	await _page(Page.Kind.PHONE)
	eq(_asked, [] as Array[StringName], "a phone waits")


func test_a_click_or_a_tap_presses_the_button_under_it() -> void:
	var page := await _page(Page.Kind.PHONE)
	var join := _button(page, "Join")
	var play := _button(page, "Play")
	if join == null or play == null:
		check(false, "no buttons")
		return
	await _click(page, play.get_global_rect().get_center())
	# "Play here" leaves the title; Back brings it up again.
	page.go_back()
	await settle()
	await _click(page, join.get_global_rect().get_center())
	eq(_asked, [&"play", &"join"] as Array[StringName], "asked")


func test_a_remote_reaches_every_button_and_ok_presses_it() -> void:
	# The start page teaches the engine the remote's OK button.
	var start := await _start(["--scene=party"])
	var page := start.current as Page
	if page == null:
		check(false, "--scene=party opens the party")
		return
	page.asked.connect(func(choice: StringName) -> void: _asked.append(choice))
	_asked.clear()
	# This PC is neither a phone nor a TV: Host is the main button, between Join (left) and Play (right).
	eq(_focused(page), "Host", "focus")
	for step: Array in [[JOY_BUTTON_DPAD_DOWN, "Host"], [JOY_BUTTON_DPAD_LEFT, "Join"], [JOY_BUTTON_DPAD_LEFT, "Join"],
			[JOY_BUTTON_DPAD_UP, "Settings"], [JOY_BUTTON_DPAD_RIGHT, "TestPages"], [JOY_BUTTON_DPAD_RIGHT, "TestPages"],
			[JOY_BUTTON_DPAD_DOWN, "Play"], [JOY_BUTTON_DPAD_RIGHT, "Play"], [JOY_BUTTON_DPAD_LEFT, "Host"],
			[JOY_BUTTON_DPAD_UP, "TestPages"], [JOY_BUTTON_DPAD_DOWN, "Play"], [JOY_BUTTON_DPAD_LEFT, "Host"]]:
		await _pad(start, step[0])
		eq(_focused(page), step[1], "after pad button %d" % step[0])
	# Read before OK: hosting then hides the title.
	var frame := _button(page, "Host").get_theme_stylebox("focus") as StyleBoxFlat
	check(frame.border_width_left >= 8, "the focus frame is thick")
	past_fresh(page)
	await _pad(start, JOY_BUTTON_A)
	eq(_asked, [&"host"] as Array[StringName], "OK asked")


func test_test_pages_shows_the_trial_page() -> void:
	var start := await _start(["--scene=party"])
	var b := _button(start, "TestPages")
	if b == null:
		check(false, "no Test pages button")
		return
	b.pressed.emit()
	await settle()
	eq(start.current, null, "the party closed")
	check(start.buttons[0].is_visible_in_tree(), "the trial page shows")
	eq(_focused(start), "Pick_speed", "focus on it")


func test_the_app_opens_the_party_unless_a_flag_names_a_scene() -> void:
	var app := await _app([])
	check(app.current is Page, "no flag: the party")
	unmount()
	app = await _app(["--scene=speed"])
	check(app.current != null and not app.current is Page, "--scene=speed: the speed test")
	unmount()
	var mounted := await _start([])
	eq(mounted.current, null, "a start page that is not the app's scene stays")


func test_back_on_the_title_leaves_the_app() -> void:
	var app := await _app([])
	var quits := [0]
	app.quit_app = func() -> void: quits[0] += 1
	app.go_back()
	eq(quits[0], 1, "quit")
	check(app.current is Page, "the title is still there")


func test_back_on_the_title_stays_inside_the_phone_app() -> void:
	var app := await _app(["--feed-port=0", "--feed-token=trial"])
	var quits := [0]
	app.quit_app = func() -> void: quits[0] += 1
	app.go_back()
	eq(quits[0], 0, "never quits")
	check(app.current is Page, "the title is still there")


func test_back_on_the_test_pages_goes_one_step_to_the_title() -> void:
	var app := await _app([])
	var quits := [0]
	app.quit_app = func() -> void: quits[0] += 1
	var b := _button(app, "TestPages")
	if b == null:
		check(false, "no Test pages button")
		return
	b.pressed.emit()
	await settle()
	eq(app.current, null, "on the test pages")
	app.go_back()
	await settle()
	check(app.current is Page, "Back shows the title")
	eq(quits[0], 0, "not quit")


func test_a_hidden_title_is_not_refreshed() -> void:
	var page := await _page(Page.Kind.PHONE)
	var title := page.title
	var before := title.refreshes
	check(before > 0, "laid out once shown")
	page.get_parent().set("size", Vector2i(1280, 800))
	await settle()
	eq(title.refreshes, before + 1, "a new size is laid out")
	title.visible = false
	page.get_parent().set("size", Vector2i(1920, 1080))
	await settle()
	eq(title.refreshes, before + 1, "hidden: left alone")
	title.visible = true
	await settle()
	eq(title.refreshes, before + 2, "laid out when shown again")
