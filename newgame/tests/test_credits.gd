## "Credits" at the end of Settings and its "Licenses" page: the approved words and no others, the way there and back,
## the license texts in full, built a few blocks at a time and scrolled by finger, stick, d-pad and remote.
extends "res://tests/case.gd"

const Readability := preload("res://tests/readability.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Gate := preload("res://scripts/party/screens/settings_gate.gd")
const CreditWords := preload("res://scripts/party/screens/credit_words.gd")
const MusicPage := preload("res://scripts/party/screens/music_page.gd")
const LicenseText := preload("res://scripts/party/screens/license_text.gd")
const LicensesPage := preload("res://scripts/party/screens/licenses_page.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const Limits := preload("res://scripts/limits.gd")

## Word for word as the owner approved them.
const LINES: Array[String] = [
	"Thumb Party is made with Godot Engine.",
	"Fonts: Fredoka and Nunito",
	"Music made with ACE Music - acemusic.ai",
	"Hosts' voices made with AI: Qwen3-TTS and dots.tts",
	"Some sounds made with Stable Audio 3. Powered by Stability AI",
]
const SCREENS: Array = [
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(1024, 768), Rect2(0, 0, 1024, 748)],
	[Vector2i(1280, 720), Rect2(0, 0, 1280, 720)],
]
const FONT_FILES: Array[String] = ["res://assets/fonts/fredoka/OFL.txt", "res://assets/fonts/nunito/OFL.txt"]
## One frame's share that opening "Licenses" may take.
const MOST_OPEN_MS := 8.0

var _shell: Page


func unmount() -> void:
	_shell = null
	super()


func _open(kind: Page.Kind, screen: Array) -> void:
	_shell = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	_shell.kind = kind
	_shell.safe = screen[1]
	_shell.graphics = Graphics.new(FakeGraphicsFile.new(""))
	await mount(_shell, screen[0])
	(_shell.title.settings as Button).pressed.emit()
	await settle()


func _button(node_name: String) -> Button:
	for node: Node in _shell.find_children(node_name, "Button", true, false):
		if (node as Button).is_visible_in_tree():
			return node as Button
	return null


func _press(node_name: String) -> bool:
	var button := _button(node_name)
	check(button != null, "the button " + node_name)
	if button == null:
		return false
	button.pressed.emit()
	await settle()
	return true


func _focus() -> String:
	var at := _shell.get_viewport().gui_get_focus_owner()
	return "" if at == null else String(at.name)


## Every word the page in front shows, sorted.
func _words() -> Array[String]:
	var out: Array[String] = []
	var front: Control = _shell.settings.front_page()
	for node: Node in front.find_children("*", "Control", true, false):
		if (node is Label or node is Button) and (node as Control).is_visible_in_tree():
			out.append(str(node.get("text")))
	out.sort()
	return out


func _sorted(words: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(words)
	out.sort()
	return out


func test_the_credits_page_says_the_approved_words_and_no_others() -> void:
	for kind: Page.Kind in [Page.Kind.PHONE, Page.Kind.TV]:
		await _open(kind, SCREENS[0])
		if await _press("Credits"):
			eq(_words(), _sorted(LINES + ["Back", "Credits", "Licenses"]), "the page's words")
			eq(_focus(), "Back", "the first focus")
		unmount()


func test_the_sound_page_and_the_credits_share_the_words() -> void:
	eq(MusicPage.CREDIT_WORDS, LINES[2], "the music's line")
	eq(MusicPage.VOICES_CREDIT_WORDS, LINES[3], "the voices' line")
	eq(CreditWords.MUSIC, LINES[2], "one home for the music's")
	eq(CreditWords.VOICES, LINES[3], "and for the voices'")


func test_back_and_b_lead_to_settings_with_the_focus_on_credits() -> void:
	await _open(Page.Kind.TV, SCREENS[3])
	if not await _press("Credits"):
		return
	await _press("Back")
	eq(_focus(), "Credits", "after Back")
	await _press("Credits")
	check(_shell.go_back(), "B is taken")
	await settle()
	eq(_focus(), "Credits", "after B")
	await _press("Credits")
	await _press("Licenses")
	eq(_words().has("Licenses"), true, "the licenses' heading")
	eq(_focus(), "Back", "the first focus on Licenses")
	check(_shell.go_back(), "B is taken on Licenses")
	await settle()
	eq(_focus(), "Licenses", "back on Credits")
	await _press("Licenses")
	await _press("Back")
	eq(_focus(), "Licenses", "Back from Licenses")


func test_both_pages_fit_every_screen() -> void:
	for screen: Array in SCREENS:
		for kind: Page.Kind in [Page.Kind.PHONE, Page.Kind.TV]:
			await _open(kind, screen)
			var where := "%s %d" % [screen[0], kind]
			_fits(screen, where + " settings")
			if await _press("Credits"):
				_fits(screen, where + " credits")
				_lines_are_whole(screen, where)
			unmount()


# Every button inside the safe area, none on another, and no fault in the words.
func _fits(screen: Array, where: String) -> void:
	var safe: Rect2 = screen[1]
	var front: Control = _shell.settings.front_page()
	var faults: Array = Readability.check(_shell, Vector2(screen[0])).faults
	eq(faults.size(), 0, "%s: %s" % [where, faults])
	var seen: Array[Rect2] = []
	for node: Node in front.find_children("*", "Button", true, false):
		var button := node as Button
		if button.is_visible_in_tree():
			var box := button.get_global_rect()
			check(safe.grow(0.5).encloses(box), "%s: %s outside %s" % [where, button.name, box])
			for other in seen:
				check(not box.grow(-1.0).intersects(other), "%s: %s overlaps" % [where, button.name])
			seen.append(box)


# Each credit whole on one line, so none leaves a word alone on a second; as large as the words of Settings, 0.05 of
# the safe height, or where the longest needs it a little smaller, never under 0.04.
func _lines_are_whole(screen: Array, where: String) -> void:
	var safe: Rect2 = screen[1]
	for node: Node in _shell.settings.front_page().find_children("Line*", "Label", true, false):
		var label := node as Label
		check(label.get_line_count() == 1, "%s: %d lines: %s" % [where, label.get_line_count(), label.text])
		var px := label.get_theme_font_size("font_size")
		check(px >= int(safe.size.y * 0.04) and px <= int(safe.size.y * 0.05), "%s: text size %d" % [where, px])
		check(safe.grow(0.5).encloses(label.get_global_rect()), "%s: outside: %s" % [where, label.text])


func test_the_licenses_are_the_makers_texts_in_full() -> void:
	var blocks := LicenseText.blocks()
	var all := "\n".join(blocks)
	var wanted: Array[String] = [Engine.get_license_text()]
	for file in FONT_FILES:
		wanted.append(FileAccess.get_file_as_string(file))
	var licenses := Engine.get_license_info()
	for key: String in licenses:
		wanted.append(str(licenses[key]))
	for text in wanted:
		var whole := text.replace("\r", "").strip_edges()
		check(whole != "" and all.contains(whole), "the whole text starting: " + whole.left(60))
	for component: Dictionary in Engine.get_copyright_info():
		check(all.contains(str(component["name"])), "the part " + str(component["name"]))
		for part: Dictionary in component["parts"]:
			for line: String in part["copyright"]:
				check(all.contains(line), "the copyright " + line)
	for block in blocks:
		check(block.split("\n").size() <= LicenseText.BLOCK_LINES, "a block of at most so many lines")
	# Every font that ships has its license here.
	for folder in DirAccess.get_directories_at("res://assets/fonts"):
		check(FONT_FILES.has("res://assets/fonts/%s/OFL.txt" % folder), "the font " + folder)


func test_licenses_builds_only_what_is_near() -> void:
	await _open(Page.Kind.PHONE, SCREENS[0])
	if not await _press("Credits") or not await _press("Licenses"):
		return
	var page := _shell.settings.front_page() as LicensesPage
	var total := LicenseText.blocks().size()
	check(total > 50, "%d blocks in all" % total)
	# A 390 px screen shows under 30 lines of 14 px: two or three blocks, and one beyond each end.
	check(page.text.built() >= 1 and page.text.built() <= 5, "%d built" % page.text.built())
	for i in 40:
		page.text.scroll_by(200.0)
	check(page.text.built() <= 5, "%d built after scrolling" % page.text.built())
	var took := await smallest(_open_once, MOST_OPEN_MS)
	check(took.size() == 1 and took[0] <= MOST_OPEN_MS, "opening took %s ms" % [took])


func _open_once() -> Array[float]:
	var page := LicensesPage.new()
	var from := Time.get_ticks_usec()
	_shell.add_child(page)
	page.lay_out(SCREENS[0][1])
	var took := (Time.get_ticks_usec() - from) / 1000.0
	_shell.remove_child(page)
	page.free()
	return [took]


func test_licenses_text_keeps_its_size_and_the_safe_width() -> void:
	# 14 points: 14/48 of a finger's least height.
	var least := ceili(14.0 * Limits.MIN_TOUCH_PX / Limits.MIN_TOUCH_PT)
	for screen: Array in SCREENS:
		await _open(Page.Kind.PHONE, screen)
		if await _press("Credits") and await _press("Licenses"):
			var safe: Rect2 = screen[1]
			var labels := _shell.settings.front_page().find_children("LicenseText*", "Label", true, false)
			check(labels.size() > 0, "text on the page")
			for node in labels:
				var label := node as Label
				check(label.get_theme_font_size("font_size") >= least, "at least %d px" % least)
				var box := label.get_global_rect()
				check(box.position.x >= safe.position.x - 0.5 and box.end.x <= safe.end.x + 0.5,
					"%s: in the safe width: %s" % [screen[0], box])
			var back := _button("Back")
			check(safe.grow(0.5).encloses(back.get_global_rect()), "Back in the safe area")
		unmount()


# Where the view stands, read from its first block on the page: that block's number times 100000, plus the px of it
# above the view. The start is 0, and in the first block this is the px scrolled.
func _at(page: LicensesPage) -> float:
	var first := 1_000_000
	var above := 0.0
	for node: Node in page.text.find_children("LicenseText*", "Label", true, false):
		var number := String(node.name).trim_prefix("LicenseText").to_int()
		if number < first:
			first = number
			above = page.text.get_global_rect().position.y - (node as Label).get_global_rect().position.y
	return first * 100000.0 + snappedf(above, 0.01)


func _send(event: InputEvent) -> void:
	_shell.get_viewport().push_input(event)
	await tree.process_frame


func _key(code: Key, pressed: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	return event


func _dpad(button: JoyButton, pressed: bool) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	return event


func _stick(value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_Y
	event.axis_value = value
	return event


func _touch(down: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.position = Vector2(422, 250)
	event.global_position = event.position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	return event


func _drag(by: float) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.position = Vector2(422, 250)
	event.global_position = event.position
	event.relative = Vector2(0, by)
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	return event


func test_remote_dpad_stick_and_finger_scroll_the_licenses() -> void:
	await _open(Page.Kind.TV, SCREENS[0])
	if not await _press("Credits") or not await _press("Licenses"):
		return
	var page := _shell.settings.front_page() as LicensesPage
	eq(_at(page), 0.0, "at the start")
	var ways: Array = [
		["remote", _key(KEY_DOWN, true), _key(KEY_DOWN, false), _key(KEY_UP, true), _key(KEY_UP, false)],
		["d-pad", _dpad(JOY_BUTTON_DPAD_DOWN, true), _dpad(JOY_BUTTON_DPAD_DOWN, false),
			_dpad(JOY_BUTTON_DPAD_UP, true), _dpad(JOY_BUTTON_DPAD_UP, false)],
		["stick", _stick(1.0), _stick(0.0), _stick(-1.0), _stick(0.0)],
	]
	for way: Array in ways:
		await _send(way[1])
		var down := _at(page)
		check(down > 0.0, "%s goes down: %s" % [way[0], down])
		await _send(way[2])
		var rest := _at(page)
		await tree.process_frame
		eq(_at(page), rest, "%s let go stands still" % way[0])
		eq(_focus(), "Back", "%s leaves the focus" % way[0])
		for i in 3:
			await _send(way[3])
			await _send(way[4])
		eq(_at(page), 0.0, "%s up stops at the start" % way[0])
	# A page just shown takes no press for a moment.
	past_fresh(page)
	await _send(_touch(true))
	await _send(_drag(-60.0))
	eq(_at(page), 60.0, "a finger moves it as far as it goes")
	await _send(_drag(500.0))
	eq(_at(page), 0.0, "and back to the start")
	await _send(_touch(false))


func test_the_end_of_the_licenses_stands_at_the_foot() -> void:
	await _open(Page.Kind.PHONE, SCREENS[0])
	if not await _press("Credits") or not await _press("Licenses"):
		return
	var page := _shell.settings.front_page() as LicensesPage
	for i in 2000:
		page.text.scroll_by(500.0)
	var end := _at(page)
	page.text.scroll_by(500.0)
	eq(_at(page), end, "no further than the end")
	var labels := page.find_children("LicenseText*", "Label", true, false)
	var foot := 0.0
	for node in labels:
		var label := node as Label
		if label.visible:
			foot = maxf(foot, label.get_global_rect().end.y)
	check(absf(foot - page.text.get_global_rect().end.y) <= 1.0,
		"the last line at the foot: %s and %s" % [foot, page.text.get_global_rect().end.y])


# A guard of the export's filter: the fonts' licenses are no resources, so only the include filter packs them.
func test_both_exports_and_the_iphone_pack_carry_the_fonts_licenses() -> void:
	var presets := ConfigFile.new()
	eq(presets.load("res://export_presets.cfg"), OK, "read")
	var sections := Array(presets.get_sections()).filter(
		func(section: String) -> bool: return not section.ends_with(".options"))
	check(sections.size() >= 2, "%d presets" % sections.size())
	var listed := FileAccess.get_file_as_string("res://tools/ios-pack-sources.txt")
	for file in FONT_FILES:
		var path := file.trim_prefix("res://")
		check(FileAccess.file_exists(file), "there: " + path)
		check(listed.contains(" " + path), "in the iPhone pack's list: " + path)
		for section: String in sections:
			var kept := str(presets.get_value(section, "include_filter", "")).split(",")
			var left := str(presets.get_value(section, "exclude_filter", "")).split(",", false)
			var name := str(presets.get_value(section, "name", ""))
			check(Array(kept).any(func(filter: String) -> bool: return path.match(filter)), name + " carries " + path)
			check(not Array(left).any(func(filter: String) -> bool: return path.match(filter)), name + " keeps " + path)
