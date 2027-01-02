## The page "Data sharing": the brief's words, nothing picked at first, an answer saved at once, "Later" until every
## shown question has one, and the readability floors on all five screens.
extends "res://tests/case.gd"

const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const Page := preload("res://scripts/party/screens/sharing_page.gd")
const Readability := preload("res://tests/readability.gd")

const SCREENS: Array[Vector2i] = [Vector2i(956, 440), Vector2i(844, 390), Vector2i(1280, 800), Vector2i(1920, 1080),
	Vector2i(960, 540)]


func _open(screen := Vector2i(844, 390), from_settings := false, tv := false) -> Page:
	SharingFile.default_path = run_path("page_sharing.json")
	DirAccess.remove_absolute(SharingFile.default_path)
	return _again(screen, from_settings, tv)


func _again(screen := Vector2i(844, 390), from_settings := false, tv := false) -> Page:
	var page := Page.new(from_settings, tv)
	mount(page, screen)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.lay_out(Rect2(Vector2.ZERO, screen))
	page.show_page()
	return page


func _button(page: Page, node_name: String) -> Button:
	return page.find_child(node_name, true, false) as Button


func _words(page: Page) -> Array[String]:
	var out: Array[String] = []
	for node in page.find_children("*", "Control", true, false):
		if (node is Label or node is Button) and (node as Control).is_visible_in_tree():
			out.append(String(node.get("text")))
	return out


func test_first_look_has_the_words_and_nothing_picked() -> void:
	var words := _words(_open())
	for want: String in ["Data sharing", "Send crash reports?",
			"If the game breaks, it sends what went wrong and on which device. No names.", "Share play stats?",
			"How games go, how buttons get used, and on which device. No names, no ads.", "No", "Yes", "Later",
			"Privacy", "For an adult to answer. Change it any time in Settings."]:
		check(words.has(want), "shows '%s', got %s" % [want, words])
	check(not words.has("Done"), "no Done before an answer")


## The approved sentence of the crash consent words (consent_text.dart), word for word.
const DETAILS := "It also includes technical details about the device that help find the cause, such as memory, " \
	+ "storage, battery level, screen size, processor and kind of connection (Wi-Fi or not)."


func test_the_crash_question_names_the_technical_details_in_two_lines() -> void:
	for screen in SCREENS:
		var page := _open(screen)
		await tree.process_frame
		var details := page.find_child("Crash_details", true, false) as Label
		check(details != null and details.text == DETAILS, "%s: the sentence is on the page" % screen)
		if details == null:
			continue
		var card := (details.get_parent() as Control).get_global_rect()
		check(card.grow(0.5).encloses(details.get_global_rect()), "%s: the sentence %s leaves its card %s" % [screen, details.get_global_rect(), card])
		for node_name: String in ["Crash_words", "Crash_no", "Crash_yes"]:
			var other := page.find_child(node_name, true, false) as Control
			check(not other.get_global_rect().intersects(details.get_global_rect()),
				"%s: the sentence is on %s" % [screen, node_name])
		check(page.find_child("Stats_details", true, false) == null, "%s: only the crash question" % screen)


func test_an_answer_counts_at_once_and_done_waits_for_both() -> void:
	var page := _open()
	_button(page, "Crash_yes").pressed.emit()
	check(SharingFile.new().crash() == "yes", "saved at once, got '%s'" % SharingFile.new().crash())
	check(SharingFile.new().stats() == "", "the other question stays open")
	check(_button(page, "Later").visible and not _button(page, "Done").visible, "one answer: still Later")
	check(_button(page, "Crash_yes").text == "✓ Yes", "the pick shows, got " + _button(page, "Crash_yes").text)
	_button(page, "Stats_no").pressed.emit()
	check(SharingFile.new().stats() == "no", "no is saved too")
	check(_button(page, "Done").visible and not _button(page, "Later").visible, "both answered: Done")


func test_a_device_without_crash_reports_asks_one_question() -> void:
	Page.can_crash = func() -> bool: return false
	var page := _open()
	check(_button(page, "Crash_yes") == null or not _button(page, "Crash_yes").is_visible_in_tree(), "no crash card")
	_button(page, "Stats_yes").pressed.emit()
	check(_button(page, "Done").visible, "the one answer is enough")


func test_offered_and_needed() -> void:
	SharingFile.default_path = run_path("page_sharing.json")
	DirAccess.remove_absolute(SharingFile.default_path)
	Page.can_crash = func() -> bool: return false
	Page.can_stats = func() -> bool: return false
	check(not Page.offered() and not Page.needed(), "nothing to send: no page")
	Page.can_stats = func() -> bool: return true
	check(Page.offered() and Page.needed(), "unanswered: needed")
	SharingFile.new().answer_stats(false)
	check(not Page.needed(), "answered: not needed")


func test_from_settings_there_is_back_and_the_id_in_fours() -> void:
	var page := _open(Vector2i(844, 390), true)
	SharingFile.new().adopt_install("0123456789abcdef0123456789abcdef")
	page = _again(Vector2i(844, 390), true)
	var words := _words(page)
	check(words.has("Back") and not words.has("Later") and not words.has("Done"), "Back only, got %s" % [words])
	check(words.has("Controller ID\n0123 4567 89ab cdef 0123 4567 89ab cdef"), "id in fours, got %s" % [words])
	check(not _words(_open()).any(func(w: String) -> bool: return w.begins_with("Controller ID")), "not at start")


func test_privacy_opens_the_old_address_and_a_tv_shows_it() -> void:
	var opened: Array[String] = []
	Page.open_url = func(url: String) -> void: opened.append(url)
	var address := "https://devtestman187.github.io/game-controller/privacy.html"
	_button(_open(), "Privacy").pressed.emit()
	check(opened == [address], "opens the address, got %s" % [opened])
	var tv := _open(Vector2i(1920, 1080), false, true)
	_button(tv, "Privacy").pressed.emit()
	check(opened.size() == 1, "a TV opens nothing")
	check(_words(tv).any(func(w: String) -> bool: return w.replace("\n", "") == address), "the TV shows it")


func test_readable_on_every_screen() -> void:
	for screen in SCREENS:
		for from_settings: bool in [false, true]:
			var page := _open(screen, from_settings)
			_button(page, "Crash_yes").pressed.emit()
			_button(page, "Stats_no").pressed.emit()
			await tree.process_frame
			var result := Readability.check(page, Vector2(screen))
			var found: Array = result.faults
			var seen: int = result.seen
			check(seen >= 10 and found.is_empty(), "%s settings %s: %s" % [screen, from_settings, found])
		var tv := _open(screen, false, true)
		_button(tv, "Privacy").pressed.emit()
		await tree.process_frame
		var faults: Array = Readability.check(tv, Vector2(screen)).faults
		check(faults.is_empty(), "%s with the address: %s" % [screen, faults])
