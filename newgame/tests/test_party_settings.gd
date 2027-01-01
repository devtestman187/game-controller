## Settings from the title: a phone changes its name, stick, camera, tilt and picture switches; a big screen only the
## picture switches this machine offers. Each press goes to the file the trial pages read, and is read back with their
## own reader. Buttons are pressed with mouse events.
extends "res://tests/case.gd"

const Readability := preload("res://tests/readability.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Gate := preload("res://scripts/party/screens/settings_gate.gd")
const SettingsPage := preload("res://scripts/party/screens/settings_page.gd")
const Graphics := preload("res://scripts/graphics.gd")
const GraphicsFile := preload("res://scripts/graphics_file.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const Options := preload("res://scripts/race/race_options.gd")
const CameraAbove := preload("res://scripts/race/race_camera_above.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")
const JoinPage := preload("res://scripts/join/join_page.gd")
const Finder := preload("res://scripts/join/finder.gd")
const FakeFinder := preload("res://scripts/join/fake_finder.gd")
const LastHost := preload("res://scripts/join/last_host_file.gd")
const FakeLastHost := preload("res://tests/fake_last_host_file.gd")

const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
var TUNING_PATH := run_path("settings_tuning.json")
var NAME_PATH := run_path("settings_name.json")
const PHONE_ROWS: Array[String] = ["name_0", "stick_size_minus", "stick_size_plus", "camera_view_0",
	"camera_view_2", "camera_tilt_deg_minus", "camera_tilt_deg_plus", "color_help_0", "color_help_1", "color_help_2",
	"FloatingStick", "Motion", "Upscale", "Back"]

var _race: FakeRaceFile
var _drawing: FakeGraphicsFile
var _page: Page
var _old_name := ""
var _old_tuning := ""
var _old_net: Array[Callable] = []
## Whether the page's screen has a finger; no test depends on the machine it runs on.
var _touch := false


func unmount() -> void:
	_page = null
	_touch = false
	super()
	DirAccess.remove_absolute(TUNING_PATH)
	DirAccess.remove_absolute(NAME_PATH)
	if _old_name != "":
		NameFile.default_path = _old_name
		Gate.default_tuning_path = _old_tuning
		_old_name = ""
		JoinPage.default_finder = _old_net[0]
		JoinPage.default_interfaces = _old_net[1]
		JoinPage.default_last_host = _old_net[2]


## hz above 60 offers "Extra smooth", a Metal chip offers "Sharper picture".
func _graphics(hz: float, sharper: bool) -> Graphics:
	_drawing = FakeGraphicsFile.new()
	return Graphics.new(_drawing, func() -> float: return hz, Graphics.Kind.MOBILE,
		FakeGpu.new("metal", "mobile", sharper))


func _open(kind: Page.Kind, hz := 120.0, sharper := true, screen: Array = SCREENS[1], name := "") -> Page:
	DirAccess.remove_absolute(TUNING_PATH)
	DirAccess.remove_absolute(NAME_PATH)
	DirAccess.make_dir_recursive_absolute(RunFolder.path)
	if _old_name == "":
		_old_name = NameFile.default_path
		_old_tuning = Gate.default_tuning_path
		# Join is pressed here: it must not search the real network.
		_old_net = [JoinPage.default_finder, JoinPage.default_interfaces, JoinPage.default_last_host]
		JoinPage.default_finder = func(_interfaces: Callable) -> Finder: return FakeFinder.new()
		JoinPage.default_interfaces = func() -> Array: return []
		JoinPage.default_last_host = func() -> LastHost: return FakeLastHost.new()
	NameFile.default_path = NAME_PATH
	Gate.default_tuning_path = TUNING_PATH
	if name != "":
		NameFile.new().keep(name)
	_race = FakeRaceFile.new()
	_page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	_page.kind = kind
	_page.safe = screen[1]
	_page.graphics = _graphics(hz, sharper)
	_page.race_file = _race
	_page.has_touch = func() -> bool: return _touch
	await mount(_page, screen[0])
	return _page


func _seen(node_name: String) -> Button:
	for node: Node in _page.find_children(node_name, "Button", true, false):
		var b := node as Button
		if b.is_visible_in_tree() and not b.is_queued_for_deletion():
			return b
	return null


## A finger on the button's middle.
func _press(node_name: String) -> void:
	var b := _seen(node_name)
	check(b != null, "no button to press: " + node_name)
	if b == null:
		return
	past_fresh(b)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = b.get_global_rect().get_center()
		event.pressed = down
		b.get_viewport().push_input(event)
	await settle()


func _words(node_name: String) -> String:
	var b := _seen(node_name)
	return "" if b == null else b.text


func _tuning() -> Tuning:
	return Tuning.from_text(GraphicsFile.new(TUNING_PATH).read())


func _options() -> Options:
	return Sliders.load_from(_race)


## "Colorblind mode" is there to set on every screen, also one with no picture switch.
func test_every_title_has_settings() -> void:
	# [kind, screen hz, has MetalFX]
	for row: Array in [[Page.Kind.PHONE, 60.0, false], [Page.Kind.BIG, 60.0, false],
			[Page.Kind.BIG, 120.0, false], [Page.Kind.BIG, 60.0, true]]:
		await _open(row[0], row[1], row[2])
		check(_seen("Settings") != null, "Settings on kind %s, %s hz, sharper %s" % row)
		unmount()


func test_a_big_screen_shows_the_offered_switches_alone() -> void:
	await _open(Page.Kind.BIG, 120.0, false)
	await _press("Settings")
	eq(_words("Motion"), "Extra smooth: Off", "the switch's words")
	for absent: String in ["Upscale", "FloatingStick", "name_0", "camera_view_0", "stick_size_plus"]:
		check(_seen(absent) == null, absent + " is not on a big screen without it")


## A tablet is BIG, but a finger can set everything a phone sets: the same rows, in the same file, at the same steps.
func test_a_tablet_with_a_finger_offers_the_phone_rows_too() -> void:
	_touch = true
	await _open(Page.Kind.BIG, 120.0, true)
	await _press("Settings")
	for wanted: String in PHONE_ROWS:
		check(_seen(wanted) != null, "a tablet with a finger shows " + wanted)


func test_a_tv_with_a_finger_still_offers_no_settings_it_cannot_use() -> void:
	_touch = true
	await _open(Page.Kind.TV, 60.0, false)
	# A TV skips the title: Back leads to it.
	_page.go_back()
	await settle()
	await _press("Settings")
	check(_seen("color_help_0") != null, "a TV has Colorblind mode")
	for absent: String in ["name_0", "camera_view_0", "stick_size_plus", "FloatingStick", "Motion"]:
		check(_seen(absent) == null, absent + " is not on a TV at 60 Hz")


func test_a_tablet_with_a_finger_sets_the_camera_and_the_stick_size() -> void:
	_touch = true
	await _open(Page.Kind.BIG, 120.0, true)
	await _press("Settings")
	await _press("camera_view_2")
	eq(_options().camera_view, CameraAbove.View.BEHIND, "the third choice is Behind, on a tablet")
	await _press("stick_size_minus")
	check(is_equal_approx(_tuning().stick_size, 1.9), "one step down from 200%%: %s" % _tuning().stick_size)


func test_a_tablet_with_a_finger_reads_its_settings_at_two_screens() -> void:
	for screen: Array in [[Vector2i(2560, 1600), Rect2(0, 0, 2560, 1600)], [Vector2i(1280, 800), Rect2(0, 0, 1280, 800)]]:
		_touch = true
		await _open(Page.Kind.BIG, 120.0, true, screen, "WWWWWWWWWW")
		_read("title", screen)
		await _press("Settings")
		check(_seen("name_0") != null, "Settings has the phone rows at %s" % screen[0])
		_read("settings", screen)
		unmount()


func test_stick_size_and_floating_stick_go_to_the_trials_file() -> void:
	await _open(Page.Kind.PHONE)
	await _press("Settings")
	# A new player's stick is 200%, a step is 10 points.
	await _press("stick_size_minus")
	check(is_equal_approx(_tuning().stick_size, 1.9), "one step down from 200%%: %s" % _tuning().stick_size)
	await _press("stick_size_plus")
	await _press("stick_size_plus")
	check(is_equal_approx(_tuning().stick_size, 2.1), "two steps up from 190%%: %s" % _tuning().stick_size)
	eq(_words("FloatingStick"), "Floating stick: On", "the start")
	await _press("FloatingStick")
	eq(_tuning().floating_stick, false, "switched off")
	eq(_words("FloatingStick"), "Floating stick: Off", "the words follow")


func test_camera_and_tilt_go_to_the_races_file() -> void:
	await _open(Page.Kind.PHONE)
	var start := Options.new()
	start.camera_tilt_deg = 60.0
	Sliders.save(start, _race)
	await _press("Settings")
	await _press("camera_view_2")
	eq(_options().camera_view, CameraAbove.View.BEHIND, "the third choice is Behind")
	await _press("camera_tilt_deg_plus")
	eq(_options().camera_tilt_deg, 65.0, "one step of 5 up from 60")
	await _press("camera_tilt_deg_minus")
	await _press("camera_tilt_deg_minus")
	eq(_options().camera_tilt_deg, 55.0, "two steps down from 65")


## Once to change it, and once to show what was really kept.
func test_a_press_reads_its_file_twice_at_most() -> void:
	var race := FakeRaceFile.new()
	var tuning := FakeGraphicsFile.new()
	var page := SettingsPage.new(true, _graphics(60.0, false), race, tuning, NameFile.new())
	await mount(page, SCREENS[1][0])
	page.lay_out(SCREENS[1][1])
	page.show_page()
	# [the button, reads of the race's file, reads of the stick's file]; each press shows both files once.
	for row: Array in [["camera_tilt_deg_plus", 2, 1], ["camera_view_2", 2, 1], ["stick_size_minus", 1, 2],
			["FloatingStick", 1, 2]]:
		race.reads = 0
		tuning.reads = 0
		(page.find_child(row[0], true, false) as Button).pressed.emit()
		eq([race.reads, tuning.reads], [row[1], row[2]], "reads for %s" % row[0])


func test_picture_switches_go_to_the_graphics_file() -> void:
	await _open(Page.Kind.PHONE)
	await _press("Settings")
	eq(_words("Motion"), "Extra smooth: Off", "off at first")
	await _press("Motion")
	await _press("Upscale")
	var read := Graphics.new(_drawing, func() -> float: return 120.0, Graphics.Kind.MOBILE, FakeGpu.new())
	eq(read.high_fps(), true, "smooth on, as a trial page reads it")
	eq(read.upscaling(), true, "sharper was off, now on")
	eq(_words("Motion"), "Extra smooth: On", "the words follow")
	eq(_words("Upscale"), "Sharper picture: On", "the words follow")


func test_a_new_name_is_kept_and_join_uses_it() -> void:
	await _open(Page.Kind.PHONE, 120.0, true, SCREENS[1], "Fox")
	await _press("Settings")
	eq(_words("name_0"), "Fox", "the name kept")
	await _press("name_0")
	_type_name("Moon")
	await _press("Done")
	eq(NameFile.new().saved(), "Moon", "the name in the phone's file")
	eq(_words("name_0"), "Moon", "the button follows")
	await _press("Back")
	await _press("Join")
	check(joining(_page).phone != null, "the phone's page opened without asking")
	if joining(_page).phone != null:
		var mine := joining(_page).phone.lobby.find_child("MyName", true, false) as Button
		eq(mine.text, "Moon", "Join uses the new name")


func test_back_from_the_name_page_keeps_the_old_name() -> void:
	await _open(Page.Kind.PHONE, 120.0, true, SCREENS[1], "Fox")
	await _press("Settings")
	await _press("name_0")
	_type_name("Moon")
	check(_page.go_back(), "Back is used by the name page")
	await settle()
	eq(NameFile.new().saved(), "Fox", "nothing changed")
	eq(_words("name_0"), "Fox", "back on Settings")


func test_an_empty_name_in_settings_removes_the_kept_one() -> void:
	await _open(Page.Kind.PHONE, 120.0, true, SCREENS[1], "Fox")
	await _press("Settings")
	await _press("name_0")
	_type_name("")
	await _press("Done")
	eq(NameFile.new().saved(), "", "removed")
	eq(_words("name_0"), "Your name", "the asking words again")
	await _press("Back")
	await _press("Join")
	check(joining(_page).namer == null and joining(_page).phone != null, "cleared counts as asked")


## A device that never had a name: Done in Settings answers the question all the same.
func test_done_with_no_name_in_settings_counts_as_asked() -> void:
	await _open(Page.Kind.PHONE)
	await _press("Settings")
	await _press("name_0")
	await _press("Done")
	eq(NameFile.new().asked(), true, "asked")


func _type_name(text: String) -> void:
	var field := _page.find_child("NameField", true, false) as LineEdit
	check(field != null, "the name field")
	if field != null:
		eq(field.placeholder_text, "Player", "no number is known on a phone out of a party")
		field.text = text


func test_back_returns_to_the_title() -> void:
	await _open(Page.Kind.PHONE)
	await _press("Settings")
	check(_seen("Join") == null, "the title is gone")
	await _press("Back")
	check(_seen("Join") != null and _seen("Settings") != null, "the title is back")
	await _press("Settings")
	check(_page.go_back(), "the device's Back leaves Settings")
	await settle()
	check(_seen("Join") != null, "the title again")


func test_every_button_can_be_reached_with_arrows() -> void:
	await _open(Page.Kind.PHONE)
	eq(_reached("Join").has("Settings"), true, "from the title's main button")
	await _press("Settings")
	var reached := _reached("name_0")
	for wanted in PHONE_ROWS:
		check(reached.has(wanted), "no way by arrows to " + wanted)
	var focused := _page.get_viewport().gui_get_focus_owner()
	check(focused != null, "something has the focus")


func _reached(from: String) -> Array[String]:
	var open_list: Array[Control] = [_seen(from)]
	var out: Array[String] = []
	while not open_list.is_empty():
		var at: Control = open_list.pop_back()
		if at == null or out.has(str(at.name)):
			continue
		out.append(str(at.name))
		for path: NodePath in [at.focus_neighbor_left, at.focus_neighbor_top, at.focus_neighbor_right,
				at.focus_neighbor_bottom]:
			if not path.is_empty():
				open_list.append(at.get_node(path) as Control)
	return out


func test_title_and_settings_read_at_four_screens() -> void:
	for screen: Array in SCREENS:
		for kind: Page.Kind in [Page.Kind.PHONE, Page.Kind.BIG]:
			await _open(kind, 120.0, true, screen, "WWWWWWWWWW")
			_read("title", screen)
			await _press("Settings")
			check(_seen("Motion") != null, "Settings is open")
			_read("settings", screen)
			unmount()


## The room between a button's words and each of its sides, as a share of its width.
func _room(b: Button, words: String) -> float:
	var wide := b.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1,
		b.get_theme_font_size("font_size")).x
	return (b.size.x - wide) / 2.0 / b.size.x


## At least 4% of the width on each side; a switch is measured in both its states.
func _has_room(b: Button, screen: Array) -> void:
	var states: Array[String] = [b.text]
	if b.text.ends_with(": On") or b.text.ends_with(": Off"):
		var label := b.text.get_slice(":", 0)
		states = [label + ": On", label + ": Off"]
	for words in states:
		check(_room(b, words) >= 0.04, "%s at %s: '%s' has %.3f of the width at each side, want 0.04"
			% [b.name, screen[0], words, _room(b, words)])


func test_settings_words_stay_clear_of_their_buttons_sides() -> void:
	for screen: Array in SCREENS:
		for kind: Page.Kind in [Page.Kind.PHONE, Page.Kind.BIG]:
			await _open(kind, 120.0, true, screen, "WWWWWWWWWW")
			await _press("Settings")
			check(_seen("Motion") != null, "Settings is open")
			for node: Node in _page.find_children("*", "Button", true, false):
				if (node as Button).is_visible_in_tree():
					_has_room(node as Button, screen)
			unmount()


## Random taps reach Settings from any test: what it writes there must not be the player's.
func test_a_test_page_writes_no_file_of_the_players() -> void:
	var page := (load("res://scenes/party.tscn") as PackedScene).instantiate() as Page
	page.kind = Page.Kind.PHONE
	await mount(page, SCREENS[1][0])
	_page = page
	await _press("Settings")
	await _press("stick_size_plus")
	page.graphics.set_high_fps(true)
	NameFile.new().keep("Mia")
	# Each really wrote, and into this run's own folder: nothing else is left for the player's file to be.
	for path: String in [Gate.default_tuning_path, Gate.default_graphics_path, NameFile.default_path]:
		check(path.begins_with(RunFolder.path + "/") and FileAccess.file_exists(path), "a test did not write " + path)


func _read(what: String, screen: Array) -> void:
	var found := Readability.check(_page, Vector2(screen[0]))
	eq(found.faults, [] as Array[String], "%s at %s" % [what, screen[0]])
	var buttons: Array[Button] = []
	for node: Node in _page.find_children("*", "Button", true, false):
		if (node as Button).is_visible_in_tree():
			buttons.append(node as Button)
	var safe: Rect2 = screen[1]
	for i in buttons.size():
		check(safe.grow(0.5).encloses(buttons[i].get_global_rect()), "%s: %s off the safe area" % [what, buttons[i].name])
		for j in range(i + 1, buttons.size()):
			check(not buttons[i].get_global_rect().grow(-0.5).intersects(buttons[j].get_global_rect()),
				"%s: %s over %s" % [what, buttons[i].name, buttons[j].name])
