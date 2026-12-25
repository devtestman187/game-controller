## The phone's name: the small file that keeps it, and the page that picks or types it.
extends "res://tests/case.gd"

const NameFile := preload("res://scripts/party/name_file.gd")
const NamePage := preload("res://scripts/party/screens/name_page.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Readability := preload("res://tests/readability.gd")

const PATH := "res://build/probe/name_test.json"
const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
## The plan's names to pick from, in its order, four to a row.
const PICKS: Array[String] = ["Ace", "Banjo", "Bubbles", "Cookie", "Dash", "Dino", "Fox", "Jelly", "Lucky", "Moon",
	"Pepper", "Pickle", "Rocket", "Star", "Tiger", "Zippy"]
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


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## The page on paper, as the phone's cover holds it, opened with this name.
func _open(current: String, screen: Array = SCREENS[1]) -> void:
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
	page.open(current)
	await settle()


func _button(node_name: String) -> Button:
	var b := page.find_child(node_name, true, false) as Button
	return b if b != null and b.is_visible_in_tree() else null


func _field() -> LineEdit:
	var field := page.find_child("NameField", true, false) as LineEdit
	return field if field != null and field.is_visible_in_tree() else null


func _press(node_name: String) -> void:
	var b := _button(node_name)
	check(b != null, node_name + " shows")
	if b != null:
		b.grab_focus()
		b.pressed.emit()


func _focused() -> String:
	var owner := view.gui_get_focus_owner()
	return str(owner.name) if owner != null else "nothing"


## The frame's width: the chosen one of a set has the thick one.
func _edge(node_name: String) -> int:
	var b := _button(node_name)
	if b == null:
		return -1
	return (b.get_theme_stylebox("normal") as StyleBoxFlat).border_width_left


## The names in the grid, and "TypeIt", whose frame is thicker than the plain one.
func _marked() -> Array[String]:
	var out: Array[String] = []
	var plain := _edge("Back")
	for node_name: String in PICKS + ["TypeIt"]:
		if _edge(node_name) > plain:
			out.append(node_name)
	return out


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		view.push_input(event)


func _neighbor(node_name: String, side: Side) -> String:
	var from := page.find_child(node_name, true, false) as Control
	var to := from.find_valid_focus_neighbor(side) if from != null else null
	return str(to.name) if to != null else "nothing"


func test_without_a_file_there_is_no_saved_name_and_one_from_the_list_is_taken() -> void:
	SavedJson.remove(PATH)
	eq(_file().saved(), "", "none saved")
	var rng := _rng(7)
	var seen: Dictionary[String, bool] = {}
	for i in 200:
		var name := _file().saved_or_pick(rng)
		check(PICKS.has(name), "from the list: '%s'" % name)
		seen[name] = true
	check(seen.size() > 1, "not always the same one: %s" % [seen.keys()])


func test_a_kept_name_is_read_by_the_next_reader() -> void:
	for pair: Array in [["Leo", "Leo"], ["  Zoë ", "Zoë"], ["D’Arcy", "D'Arcy"]]:
		eq(_file().keep(pair[0]), OK, "kept")
		eq(_file().saved(), pair[1], "read back")
		eq(_file().saved_or_pick(_rng(1)), pair[1], "not picked over")


func test_a_refused_name_is_not_kept() -> void:
	_file().keep("Leo")
	for bad: String in ["", "   ", "WWWWWWWWWWW", "Leo!"]:
		eq(_file().keep(bad), ERR_INVALID_PARAMETER, "refused '%s'" % bad)
		eq(_file().saved(), "Leo", "the old one stays after '%s'" % bad)


func test_a_broken_file_means_no_saved_name() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("{\"name\": \"Le")
	file.close()
	eq(_file().saved(), "", "cut file")
	check(PICKS.has(_file().saved_or_pick(_rng(3))), "a name from the list")
	for held: Variant in [12, "Leo!", "", ["Leo"]]:
		SavedJson.write(PATH, 1, {"name": held})
		eq(_file().saved(), "", "a file holding %s" % [held])
	SavedJson.write(PATH, 2, {"name": "Leo"})
	eq(_file().saved(), "", "a newer file")


func test_the_grid_has_the_sixteen_names_with_the_current_one_chosen_and_focused() -> void:
	await _open("Tiger")
	var title := page.find_child("Title", true, false) as Label
	eq(title.text if title != null else "", "Your name", "title")
	var words: Array[String] = []
	for node_name: String in PICKS:
		words.append(_button(node_name).text if _button(node_name) != null else "")
	eq(words, PICKS, "the names")
	for pair: Array in [["TypeIt", "Type it"], ["Done", "Done"], ["Back", "Back"]]:
		eq(_button(pair[0]).text if _button(pair[0]) != null else "", pair[1], "words")
	eq(_marked(), ["Tiger"] as Array[String], "chosen")
	eq(_focused(), "Tiger", "focus")
	eq(_field(), null, "no field yet")


func test_a_pressed_name_is_chosen_keeps_the_focus_and_done_gives_it() -> void:
	await _open("Tiger")
	_press("Moon")
	eq(_marked(), ["Moon"] as Array[String], "chosen")
	eq(_focused(), "Moon", "the focus stays")
	eq(names, [] as Array[String], "choosing is not done")
	_press("Done")
	eq(names, ["Moon"] as Array[String], "done once")


func test_type_it_opens_a_field_and_done_gives_the_typed_name() -> void:
	await _open("Tiger")
	_press("TypeIt")
	var field := _field()
	check(field != null, "field")
	if field == null:
		return
	eq(_focused(), "NameField", "ready to type")
	eq(field.text, "", "empty for a name from the list")
	eq([_button("Moon"), _button("TypeIt")], [null, null], "the grid is away")
	field.text = " Zoë "
	_press("Done")
	eq(names, ["Zoë"] as Array[String], "done")


func test_the_keyboards_enter_is_done() -> void:
	await _open("Tiger")
	_press("TypeIt")
	if _field() == null:
		check(false, "field")
		return
	_field().text = "Ada"
	_key(KEY_ENTER)
	eq(names, ["Ada"] as Array[String], "done")


func test_a_refused_name_keeps_the_field_open_and_changes_nothing() -> void:
	await _open("Tiger")
	_press("TypeIt")
	var field := _field()
	if field == null:
		check(false, "field")
		return
	for bad: String in ["", "   ", "Leo!"]:
		field.text = bad
		_press("Done")
		eq(names, [] as Array[String], "not done with '%s'" % bad)
		eq(_field(), field, "still open")
		eq(field.text, bad, "text as typed")
	field.grab_focus()
	field.edit()
	_key(KEY_ENTER)
	eq(names, [] as Array[String], "not done by Enter")
	check(field.is_editing(), "the keyboard stays")
	_press("Back")
	eq(_marked(), ["Tiger"] as Array[String], "still chosen")
	_press("Done")
	eq(names, ["Tiger"] as Array[String], "the chosen name")


func test_the_field_takes_no_more_than_ten_letters() -> void:
	await _open("Tiger")
	_press("TypeIt")
	eq(_field().max_length if _field() != null else 0, 10, "the longest name")


func test_back_leaves_the_field_first_and_then_the_page() -> void:
	await _open("Tiger")
	_press("TypeIt")
	_press("Back")
	eq([_field(), backs], [null, 0], "back to the grid")
	check(_button("Moon") != null, "the grid")
	_press("Back")
	eq(backs, 1, "leaves")
	eq(names, [] as Array[String], "nothing was done")


func test_a_typed_name_opens_in_the_field_with_done_focused() -> void:
	await _open("Zoë")
	eq(_field().text if _field() != null else "", "Zoë", "the name shows")
	eq(_focused(), "Done", "no keyboard yet")
	_press("Back")
	eq(_marked(), ["TypeIt"] as Array[String], "the typed one is chosen")
	_press("Done")
	eq(names, ["Zoë"] as Array[String], "kept")


## A real click on the button, then a picture: the caret stands after the name's last letter.
func test_type_it_puts_the_caret_after_a_typed_name() -> void:
	await _open("Zed")
	_press("Back")
	var at := _button("TypeIt").get_global_rect().get_center()
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.pressed = down
		view.push_input(click)
	await settle()
	check(_field() != null, "the field is open")
	if _field() != null:
		eq([_field().text, _field().caret_column], ["Zed", 3], "text and caret")


func test_opening_again_starts_at_the_grid() -> void:
	await _open("Tiger")
	_press("TypeIt")
	page.open("Fox")
	eq(_field(), null, "no field")
	eq(_marked(), ["Fox"] as Array[String], "chosen")


func test_a_tap_beside_the_field_closes_the_keyboard_and_shows_done_focused() -> void:
	await _open("Tiger")
	_press("TypeIt")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	# Paper between the field and Done.
	tap.position = Vector2(422, 220)
	view.push_input(tap)
	eq(_focused(), "Done", "focus")
	check(_field() != null and not _field().is_editing(), "not typing")
	eq(names, [] as Array[String], "a tap is not Done")


func test_a_remote_walks_the_grid_and_reaches_every_button() -> void:
	await _open("Tiger")
	# Rows of four: Ace Banjo Bubbles Cookie / Dash Dino Fox Jelly / Lucky Moon Pepper Pickle / Rocket Star Tiger Zippy.
	var moves: Array = [
		["Ace", SIDE_LEFT, "Ace"], ["Ace", SIDE_RIGHT, "Banjo"], ["Cookie", SIDE_RIGHT, "Cookie"],
		["Ace", SIDE_TOP, "Back"], ["Banjo", SIDE_TOP, "Back"], ["Bubbles", SIDE_TOP, "TypeIt"],
		["Cookie", SIDE_TOP, "TypeIt"], ["Back", SIDE_RIGHT, "TypeIt"], ["TypeIt", SIDE_LEFT, "Back"],
		["Back", SIDE_BOTTOM, "Ace"], ["TypeIt", SIDE_BOTTOM, "Cookie"], ["Fox", SIDE_BOTTOM, "Pepper"],
		["Fox", SIDE_TOP, "Bubbles"], ["Rocket", SIDE_BOTTOM, "Done"], ["Zippy", SIDE_BOTTOM, "Done"],
		["Done", SIDE_TOP, "Tiger"], ["Done", SIDE_BOTTOM, "Done"],
	]
	for move: Array in moves:
		eq(_neighbor(move[0], move[1]), move[2], "from %s, side %s" % [move[0], move[1]])
	_press("Moon")
	eq(_neighbor("Done", SIDE_TOP), "Moon", "up from Done goes to the chosen name")


func test_a_remote_gets_into_and_out_of_the_field() -> void:
	await _open("Tiger")
	_press("TypeIt")
	_key(KEY_DOWN)
	eq(_focused(), "Done", "down")
	_key(KEY_UP)
	eq(_focused(), "NameField", "up")
	_key(KEY_UP)
	eq(_focused(), "Back", "up again")
	_key(KEY_DOWN)
	eq(_focused(), "NameField", "down again")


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
		await _open("Tiger", screen)
		_press("TypeIt")
		var box := _button("Done").get_global_rect()
		check(box.end.y <= size_px.y * 765.0 / 1600.0, "%s: Done under the keyboard: %s" % [size_px, box])
		check(box.size.y >= 48.0, "%s: Done is a finger high: %s" % [size_px, box])
		unmount()


func test_one_tap_on_done_above_the_keyboard_gives_the_typed_name() -> void:
	await _open("Tiger")
	_press("TypeIt")
	_field().text = "Mia"
	var at := _button("Done").get_global_rect().get_center()
	# 765 of 1600 of this screen's 390 is 186.
	check(at.y < 186.0, "Done under the keyboard: %s" % at)
	await _click(at)
	eq(names, ["Mia"] as Array[String], "one tap")


func test_a_tap_on_a_typed_names_field_raises_done_until_the_field_is_left() -> void:
	await _open("Zoë")
	var low := Parts.main_rect(SCREENS[1][1])
	check(_button("Done").get_global_rect().is_equal_approx(low), "no keyboard yet: main place")
	await _click(_field().get_global_rect().get_center())
	var up := _button("Done").get_global_rect()
	check(up.end.y < 186.0, "Done under the keyboard: %s" % up)
	_press("Back")
	check(_button("Done").get_global_rect().is_equal_approx(low), "back in the grid: main place")


func test_both_states_are_readable_with_done_in_its_place() -> void:
	for screen: Array in SCREENS:
		var size_px: Vector2i = screen[0]
		var area: Rect2 = screen[1]
		await _open("Tiger", screen)
		_check_screen("grid %s" % size_px, screen, 20, Parts.main_rect(area))
		var cells: Array[Rect2] = []
		for node_name: String in PICKS:
			if _button(node_name) == null:
				continue
			var cell := _button(node_name).get_global_rect()
			check(cell.size.y >= 48.0, "%s is a finger high: %s" % [node_name, cell.size.y])
			for other in cells:
				check(not cell.intersects(other), "%s overlaps: %s" % [node_name, cell])
			check(not cell.intersects(Parts.main_rect(area)), node_name + " clear of Done")
			check(not cell.intersects(Parts.corner_rect(area)), node_name + " clear of Type it")
			cells.append(cell)
		_press("TypeIt")
		var field := _field()
		check(field != null, "field")
		if field != null:
			field.text = WIDEST
			await settle()
			# The keyboard is up: Done stands in the top right corner.
			_check_screen("typing %s" % size_px, screen, 3, Parts.corner_rect(area))
			check(not field.get_global_rect().intersects(_button("Done").get_global_rect()), "field clear of Done")
			_check_field("typing %s" % size_px, field, size_px)
		unmount()


func _check_screen(what: String, screen: Array, texts: int, done_at: Rect2) -> void:
	var size_px: Vector2i = screen[0]
	# From the holder, so that the paper under the title counts.
	var found: Dictionary = Readability.check(page.get_parent(), Vector2(size_px))
	eq(found.faults, [] as Array[String], what)
	eq(found.seen, texts, what + ": texts")
	if _button("Done") == null:
		check(false, what + ": Done shows")
		return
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
