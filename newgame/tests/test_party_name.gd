## The phone's name: the small file that keeps it, and the page that types it. No name is ready-made: without one a
## player is "Player N".
extends "res://tests/case.gd"

const NameFile := preload("res://scripts/party/name_file.gd")
const NamePage := preload("res://scripts/party/screens/name_page.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Style := preload("res://scripts/style.gd")
const Readability := preload("res://tests/readability.gd")

var PATH := run_path("name_test.json")
const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
## Ten of the widest letter: the longest name there is.
const WIDEST := "WWWWWWWWWW"

var page: NamePage
var view: SubViewport
var names: Array[String] = []
var backs := 0


func unmount() -> void:
	super()
	page = null
	view = null
	names = []
	backs = 0
	SavedJson.remove(PATH)


func _file() -> NameFile:
	return NameFile.new(PATH)


## The page on paper, as the phone's cover holds it, opened with this kept name and party number.
func _open(current: String, screen: Array = SCREENS[1], number := 0) -> void:
	var holder := Control.new()
	var paper := Parts.paper()
	var size_px: Vector2i = screen[0]
	paper.size = Vector2(size_px)
	holder.add_child(paper)
	page = NamePage.new()
	holder.add_child(page)
	page.done.connect(func(name: String) -> void: names.append(name))
	page.back_chosen.connect(func() -> void: backs += 1)
	view = await mount(holder, size_px)
	page.lay_out(screen[1])
	page.open(current, number)
	await settle()


func _button(node_name: String) -> Button:
	var b := page.find_child(node_name, true, false) as Button
	return b if b != null and b.is_visible_in_tree() else null


func _field() -> LineEdit:
	return page.find_child("NameField", true, false) as LineEdit


func _press(node_name: String) -> void:
	var b := _button(node_name)
	check(b != null, node_name + " shows")
	if b != null:
		b.grab_focus()
		b.pressed.emit()


func _focused() -> String:
	var owner := view.gui_get_focus_owner()
	return str(owner.name) if owner != null else "nothing"


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		view.push_input(event)


func _type(text: String) -> void:
	_field().text = text


func test_without_a_file_there_is_no_saved_name() -> void:
	SavedJson.remove(PATH)
	eq(_file().saved(), "", "none saved")


func test_a_kept_name_is_read_by_the_next_reader() -> void:
	for pair: Array in [["Leo", "Leo"], ["  Zoë ", "Zoë"], ["D’Arcy", "D'Arcy"]]:
		eq(_file().keep(pair[0]), OK, "kept")
		eq(_file().saved(), pair[1], "read back")


func test_a_refused_name_is_not_kept() -> void:
	_file().keep("Leo")
	for bad: String in ["WWWWWWWWWWW", "Leo!", "\t"]:
		eq(_file().keep(bad), ERR_INVALID_PARAMETER, "refused '%s'" % bad)
		eq(_file().saved(), "Leo", "the old one stays after '%s'" % bad)


func test_clearing_keeps_an_empty_name_so_the_device_counts_as_asked() -> void:
	for empty: String in ["", "   "]:
		_file().keep("Leo")
		eq(_file().keep(empty), OK, "cleared by '%s'" % empty)
		eq([_file().saved(), _file().asked()], ["", true], "none saved, asked")


func test_only_a_whole_file_with_a_name_or_an_empty_one_means_asked() -> void:
	SavedJson.remove(PATH)
	eq(_file().asked(), false, "no file")
	eq(_file().keep("Leo"), OK, "kept")
	eq(_file().asked(), true, "a name")
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("{\"name\": \"Le")
	file.close()
	eq(_file().asked(), false, "cut file")
	for held: Variant in [12, "Leo!", ["Leo"]]:
		SavedJson.write(PATH, 1, {"name": held})
		eq(_file().asked(), false, "a file holding %s" % [held])


func test_a_broken_file_means_no_saved_name() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("{\"name\": \"Le")
	file.close()
	eq(_file().saved(), "", "cut file")
	for held: Variant in [12, "Leo!", "", ["Leo"]]:
		SavedJson.write(PATH, 1, {"name": held})
		eq(_file().saved(), "", "a file holding %s" % [held])
	SavedJson.write(PATH, 2, {"name": "Leo"})
	eq(_file().saved(), "", "a newer file")


func test_the_page_is_only_the_title_the_field_back_and_done() -> void:
	await _open("")
	var title := page.find_child("Title", true, false) as Label
	eq(title.text if title != null else "", "Your name", "title")
	var buttons: Array[String] = []
	for node: Node in page.find_children("*", "Button", true, false):
		buttons.append(str(node.name))
	buttons.sort()
	eq(buttons, ["Back", "Done"] as Array[String], "buttons")
	check(_field() != null and _field().is_visible_in_tree(), "the field shows")
	eq(_focused(), "Done", "no keyboard yet")


func test_without_a_kept_name_the_field_is_empty_with_the_number_name_pale() -> void:
	# No number known, alone (1) and a third seat.
	for pair: Array in [[0, "Player"], [1, "Player 1"], [3, "Player 3"]]:
		await _open("", SCREENS[1], pair[0])
		eq([_field().text, _field().placeholder_text], ["", pair[1]], "number %d" % pair[0])
		var pale := _field().get_theme_color("font_placeholder_color")
		check(pale.get_luminance() > _field().get_theme_color("font_color").get_luminance(), "paler than typed text")
		unmount()


func test_a_kept_name_shows_in_the_field_with_done_focused() -> void:
	await _open("Zoë", SCREENS[1], 2)
	eq(_field().text, "Zoë", "the name shows")
	eq(_focused(), "Done", "no keyboard yet")
	_press("Done")
	eq(names, ["Zoë"] as Array[String], "kept")


func test_done_gives_the_typed_name() -> void:
	await _open("")
	_type(" Zoë ")
	_press("Done")
	eq(names, ["Zoë"] as Array[String], "done")


func test_done_with_nothing_or_blanks_means_no_name() -> void:
	for empty: String in ["", "   "]:
		await _open("Leo")
		_type(empty)
		_press("Done")
		eq(names, [""] as Array[String], "no name from '%s'" % empty)
		unmount()


func test_the_keyboards_enter_is_done() -> void:
	await _open("")
	_field().grab_focus()
	_field().edit()
	_type("Ada")
	_key(KEY_ENTER)
	eq(names, ["Ada"] as Array[String], "done")


func test_a_refused_name_keeps_the_field_open_and_changes_nothing() -> void:
	await _open("")
	var field := _field()
	for bad: String in ["Leo!", "\t"]:
		_type(bad)
		_press("Done")
		eq(names, [] as Array[String], "not done with '%s'" % bad)
		eq(field.text, bad, "text as typed")
	field.grab_focus()
	field.edit()
	_key(KEY_ENTER)
	eq(names, [] as Array[String], "not done by Enter")
	check(field.is_editing(), "the keyboard stays")


func test_the_field_takes_no_more_than_ten_letters() -> void:
	await _open("")
	eq(_field().max_length, 10, "the longest name")


func test_back_leaves_the_page_at_once() -> void:
	await _open("")
	_type("Ada")
	_press("Back")
	eq(backs, 1, "leaves")
	eq(names, [] as Array[String], "nothing was done")


func test_a_tap_beside_the_field_closes_the_keyboard_and_shows_done_focused() -> void:
	await _open("")
	_field().grab_focus()
	_field().edit()
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	# Paper between the field and Done.
	tap.position = Vector2(422, 220)
	view.push_input(tap)
	eq(_focused(), "Done", "focus")
	check(not _field().is_editing(), "not typing")
	eq(names, [] as Array[String], "a tap is not Done")


func test_a_remote_walks_the_column_back_field_done() -> void:
	await _open("")
	eq(_focused(), "Done", "starts on Done")
	_key(KEY_UP)
	eq(_focused(), "NameField", "up")
	_key(KEY_UP)
	eq(_focused(), "Back", "up again")
	_key(KEY_DOWN)
	eq(_focused(), "NameField", "down")
	_key(KEY_DOWN)
	eq(_focused(), "Done", "down again")


## A real press and release at this point, as a finger does it.
func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.pressed = down
		view.push_input(click)
	await settle()


## A tablet's keyboard leaves the upper 765 of 1600 free; phones are held to the same share.
func test_typing_puts_done_above_the_keyboard() -> void:
	var screens: Array = SCREENS.duplicate()
	screens.append([Vector2i(2560, 1600), Rect2(0, 0, 2560, 1600)])
	for screen: Array in screens:
		var size_px: Vector2i = screen[0]
		await _open("", screen)
		_field().grab_focus()
		_field().edit()
		var box := _button("Done").get_global_rect()
		check(box.end.y <= size_px.y * 765.0 / 1600.0, "%s: Done under the keyboard: %s" % [size_px, box])
		check(box.size.y >= 48.0, "%s: Done is a finger high: %s" % [size_px, box])
		unmount()


func test_one_tap_on_done_above_the_keyboard_gives_the_typed_name() -> void:
	await _open("")
	_field().grab_focus()
	_field().edit()
	_type("Mia")
	var at := _button("Done").get_global_rect().get_center()
	# 765 of 1600 of this screen's 390 is 186.
	check(at.y < 186.0, "Done under the keyboard: %s" % at)
	await _click(at)
	eq(names, ["Mia"] as Array[String], "one tap")


func test_a_tap_on_the_field_raises_done() -> void:
	await _open("Zoë")
	var low := Parts.main_rect(SCREENS[1][1])
	check(_button("Done").get_global_rect().is_equal_approx(low), "no keyboard yet: main place")
	await _click(_field().get_global_rect().get_center())
	var up := _button("Done").get_global_rect()
	check(up.end.y < 186.0, "Done under the keyboard: %s" % up)


func test_the_page_is_readable_before_and_while_typing() -> void:
	for screen: Array in SCREENS:
		var size_px: Vector2i = screen[0]
		var area: Rect2 = screen[1]
		await _open("", screen, 8)
		_check_screen("opened %s" % size_px, screen, Parts.main_rect(area))
		var field := _field()
		field.grab_focus()
		field.edit()
		field.text = WIDEST
		await settle()
		# The keyboard is up: Done stands in the top right corner.
		_check_screen("typing %s" % size_px, screen, Parts.corner_rect(area))
		check(not field.get_global_rect().intersects(_button("Done").get_global_rect()), "field clear of Done")
		_check_field("typing %s" % size_px, field, size_px)
		unmount()


## Three texts: the title, Back and Done.
func _check_screen(what: String, screen: Array, done_at: Rect2) -> void:
	var size_px: Vector2i = screen[0]
	# From the holder, so that the paper under the title counts.
	var found: Dictionary = Readability.check(page.get_parent(), Vector2(size_px))
	eq(found.faults, [] as Array[String], what)
	eq(found.seen, 3, what + ": texts")
	var placed := _button("Done").get_global_rect()
	check(placed.is_equal_approx(done_at), what + ": Done's place %s" % placed)


## The readability walk does not look at a LineEdit: the floor, the fit and the keyboard's half are checked here.
func _check_field(what: String, field: LineEdit, screen: Vector2i) -> void:
	var px := field.get_theme_font_size("font_size")
	# The floor of tests/readability.gd: 14 px on a phone, 2.5% of the height elsewhere.
	var floor_px := 14.0 if screen.y < 600 else screen.y * 0.025
	check(px >= floor_px, "%s: font %d under %.1f" % [what, px, floor_px])
	var need := field.get_theme_font("font").get_string_size(field.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var margins := field.get_theme_stylebox("normal").get_minimum_size()
	check(need.x + margins.x <= field.size.x, "%s: ten W cut: %s in %s" % [what, need.x, field.size.x])
	check(need.y + margins.y <= field.size.y, "%s: too high: %s in %s" % [what, need.y, field.size.y])
	var box := field.get_global_rect()
	check(box.end.y <= screen.y / 2.0, "%s: field below the upper half: %s" % [what, box])
	check(box.position.x >= 0.0 and box.end.x <= screen.x, "%s: field on screen: %s" % [what, box])
	check(not box.intersects(_button("Back").get_global_rect()), what + ": clear of Back")
	var title := page.find_child("Title", true, false) as Label
	check(not box.intersects(title.get_global_rect()), what + ": clear of the title")
