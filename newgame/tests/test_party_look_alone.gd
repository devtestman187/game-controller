## The picking page in "Play here": after the title and the name, before setup, and again from one's own toy there.
## Every press is a real one through the viewport: a mouse, a remote's keys or a pad's buttons.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const JoinParty := preload("res://scripts/join/join_party.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")

const SCREEN := Vector2i(844, 390)
## A color and a hat that the first seat does not start with, so that a pick is a change.
const PICK_COLOR := 6
const PICK_HAT := 2
const MOST_KEYS := 30
## The smallest a finger's target may be, in logical px.
const FINGER_PX := 48.0

var page: Page


func unmount() -> void:
	super()
	page = null


## The shell as a phone's title, with the name "Mia" kept unless another is given; "" keeps none.
func _title(kept := "Mia") -> void:
	eq(NameFile.new().keep(kept), OK, "the kept name")
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.PHONE
	page.safe = Rect2(Vector2.ZERO, SCREEN)
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	await mount(page, SCREEN)


## The node of this name that can be seen, or null.
func _seen(node_name: String) -> Control:
	for node: Node in page.find_children(node_name, "", true, false):
		var control := node as Control
		if control != null and control.is_visible_in_tree() and not control.is_queued_for_deletion():
			return control
	return null


func _tap(node_name: String) -> void:
	var control := _seen(node_name)
	check(control != null, node_name + " shows")
	if control == null:
		return
	var at := control.get_global_rect().get_center()
	past_fresh(page)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = down
		page.get_viewport().push_input(event)
	await settle()


func _key(code: Key) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		page.get_viewport().push_input(event)
	await settle()


func _pad(button: JoyButton) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		page.get_viewport().push_input(event)
	await settle()


## start.gd, which these tests do not run, makes a pad's A an OK.
func _add_pad_ok() -> void:
	var ok := InputEventJoypadButton.new()
	ok.button_index = JOY_BUTTON_A
	ok.device = -1
	if not InputMap.action_has_event("ui_accept", ok):
		InputMap.action_add_event("ui_accept", ok)


func _focus_name() -> String:
	var at := page.get_viewport().gui_get_focus_owner()
	return "" if at == null else str(at.name)


## "Play" up to whatever page it brings, with a host that only steps when a test says so.
func _play(kept := "Mia") -> bool:
	await _title(kept)
	await _tap("Play")
	check(page.host != null, "a party")
	if page.host == null:
		return false
	page.host.set_process(false)
	return true


## The system's Back, as start.gd hands it on once the page has stood.
func _back() -> void:
	past_fresh(page)
	check(not page.swallows_back(), "Back counts after the wait")
	check(page.go_back(), "Back is used")
	await settle()


func _party() -> Party:
	return page.host.party_host.party


func _on_picking() -> bool:
	return _seen("ChangeName") != null and _seen("TabColor") != null


## The picking page's own color tile: its tab first, then the tile.
func _pick_color(color: int) -> void:
	await _tap("TabColor")
	await _tap("Color%d" % color)


func _on_setup() -> bool:
	return page.setup != null and page.setup.is_visible_in_tree()


func _on_lobby() -> bool:
	return page.lobby != null and page.lobby.is_visible_in_tree()


## "Done" on the picking page, then the lobby's Start.
func _to_setup() -> void:
	await _tap("Done")
	await _tap("Start")


func test_play_here_shows_the_picking_page_and_done_goes_on_to_the_lobby() -> void:
	if not await _play():
		return
	check(_on_picking() and not _on_lobby(), "the picking page first")
	await _tap("Done")
	check(not _on_picking() and _on_lobby() and not _on_setup(), "the lobby after Done")


func test_a_pick_goes_into_the_party_and_is_kept() -> void:
	if not await _play():
		return
	await _pick_color(PICK_COLOR)
	await _tap("TabHat")
	await _tap("Hat%d" % PICK_HAT)
	var hat := CarParts.PICKABLE_HATS[PICK_HAT]
	eq(_party().players[0].look.color, PICK_COLOR, "the party's color")
	eq(_party().players[0].look.hat, hat, "the party's hat")
	var held := SavedJson.read(JoinParty.default_look_path, 1)
	eq(held.get("hat"), hat, "kept as the phone's")
	eq(int(held.get("color", -1)), PICK_COLOR, "with the color")


func test_the_kept_look_is_the_next_time_s() -> void:
	var hat := CarParts.PICKABLE_HATS[PICK_HAT]
	eq(JoinParty.new().wish(PICK_COLOR, hat, Callable()), OK, "kept before")
	if not await _play():
		return
	eq(_party().players[0].look.color, PICK_COLOR, "the party's color")
	eq(_party().players[0].look.hat, hat, "the party's hat")
	# Color 6 is the lion's: the page starts on the own animal.
	eq(_focus_name(), "Animal%d" % PICK_COLOR, "the page starts on it")


func test_change_name_comes_back_with_the_new_name() -> void:
	if not await _play():
		return
	await _tap("ChangeName")
	var field := _seen("NameField") as LineEdit
	check(field != null and not _on_picking(), "the name page")
	if field == null:
		return
	field.text = "Star"
	await _tap("Done")
	check(_seen("NameField") == null and _on_picking(), "the picking page again")
	eq(_party().players[0].name, "Star", "the player's name")
	eq(NameFile.new().saved(), "Star", "kept")
	eq(_toy_name(), "Star", "under the toy")


func _toy_name() -> String:
	var label := _seen("ToyName") as Label
	return "" if label == null else label.text


func test_back_from_the_name_page_returns_to_the_picking_page() -> void:
	if not await _play():
		return
	await _tap("ChangeName")
	await _back()
	check(_seen("NameField") == null and _on_picking(), "the picking page again")
	eq(_party().players[0].name, "Mia", "the same name")


func test_a_name_cleared_from_the_picking_page_is_player_1() -> void:
	if not await _play():
		return
	await _tap("ChangeName")
	var field := _seen("NameField") as LineEdit
	if field == null:
		check(false, "the name page")
		return
	eq([field.text, field.placeholder_text], ["Mia", "Player 1"], "the kept name, else the number name")
	field.text = ""
	await _tap("Done")
	eq(_party().players[0].name, "Player 1", "the player's name")
	eq(NameFile.new().saved(), "", "the kept one is gone")


## No name page opens by itself alone, and nothing is picked for the player.
func test_a_first_start_alone_is_player_1() -> void:
	if not await _play(""):
		return
	eq(_party().players[0].name, "Player 1", "the name")
	eq(_toy_name(), "Player 1", "under the toy")


func test_ones_own_toy_on_setup_opens_the_page_again() -> void:
	if not await _play():
		return
	await _to_setup()
	var mine := _seen("MyHead") as Button
	check(mine != null, "the own toy is a button")
	if mine == null:
		return
	check(mine.size.x >= FINGER_PX and mine.size.y >= FINGER_PX, "large enough for a finger: %s" % mine.size)
	check(Rect2(Vector2.ZERO, SCREEN).encloses(mine.get_global_rect()), "on the screen")
	for other: String in ["Start", "Short", "Medium", "Long"]:
		check(not mine.get_global_rect().intersects(_seen(other).get_global_rect()), "clear of " + other)
	var box := mine.get_theme_stylebox("normal") as StyleBoxFlat
	check(box != null and box.border_width_left > 0, "framed, so that it looks tappable")
	await _tap("MyHead")
	check(_on_picking() and not _on_setup(), "the picking page again")
	await _pick_color(PICK_COLOR)
	await _tap("Done")
	check(not _on_picking() and _on_setup(), "back on setup")
	eq(_party().players[0].look.color, PICK_COLOR, "the pick holds")
	eq(_focus_name(), "MyHead", "the focus where it was")


func test_back_leaves_to_where_the_page_came_from() -> void:
	if not await _play():
		return
	await _to_setup()
	await _tap("MyHead")
	await _back()
	check(not _on_picking() and _on_setup(), "from setup back to setup")
	await _back()
	check(_on_lobby() and not _on_setup(), "setup's Back to the lobby")
	await _tap("MyHead")
	await _back()
	check(_on_lobby() and not _on_picking(), "from the lobby's picking page back to the lobby")
	await _back()
	check(page.title.visible and page.host == null, "the lobby's Back to the title")
	await _tap("Play")
	page.host.set_process(false)
	check(_on_picking(), "the picking page again")
	await _back()
	check(page.title.visible and page.host == null and not _on_picking(), "from the first page to the title")


func test_a_page_just_come_up_takes_no_back() -> void:
	if not await _play():
		return
	check(_on_picking() and page.swallows_back(), "Back waits on the picking page")


## Every button that can be seen is the picking page's own: the first time, from the lobby and from setup.
func test_nothing_shows_under_the_picking_page() -> void:
	if not await _play():
		return
	_check_only_the_picking_pages_buttons("at first")
	await _tap("Done")
	await _tap("MyHead")
	_check_only_the_picking_pages_buttons("from the lobby")
	await _to_setup()
	await _tap("MyHead")
	_check_only_the_picking_pages_buttons("from setup")


func _check_only_the_picking_pages_buttons(what: String) -> void:
	var picking := _seen("LookPage")
	check(picking != null, what + ": the picking page")
	if picking == null:
		return
	var under: Array[String] = []
	for node: Node in page.find_children("*", "Button", true, false):
		var button := node as Button
		if button.is_visible_in_tree() and not picking.is_ancestor_of(button):
			under.append(str(button.name))
	eq(under, [] as Array[String], what + ": buttons under the page")


func test_a_new_party_goes_to_the_lobby_with_the_own_toy() -> void:
	if not await _play():
		return
	await _pick_color(PICK_COLOR)
	await _to_setup()
	await _tap("Start")
	page.host.party_host.ask(Asks.What.END, _party().turn)
	page.host.party_host.ask(Asks.What.FRESH, _party().turn)
	eq(_party().phase, Party.Phase.LOBBY, "a new party")
	page.host.stepped.emit()
	await settle()
	check(_on_lobby() and not _on_setup() and not _on_picking() and _seen("MyHead") != null,
		"the lobby with the own toy")


func test_a_remote_picks_and_goes_on_and_comes_again() -> void:
	if not await _play():
		return
	eq(_focus_name(), "Animal0", "the focus starts on the own animal")
	await _key(KEY_RIGHT)
	eq(_focus_name(), "Animal1", "right")
	await _key(KEY_ENTER)
	eq(_party().players[0].look.animal, "cat", "OK picks")
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	eq(_focus_name(), "Done", "down to Done")
	await _key(KEY_ENTER)
	check(_on_lobby(), "the lobby")
	eq(_focus_name(), "Start", "the focus on Start")
	await _key(KEY_LEFT)
	eq(_focus_name(), "MyHead", "left of the lobby's Start is the own toy")
	await _key(KEY_UP)
	eq(_focus_name(), "Back", "up to Back")
	await _key(KEY_DOWN)
	eq(_focus_name(), "Start", "down to Start")
	await _key(KEY_ENTER)
	check(_on_setup(), "setup")
	for i in MOST_KEYS:
		if _focus_name() == "Start":
			break
		await _key(KEY_DOWN)
	await _key(KEY_LEFT)
	eq(_focus_name(), "MyHead", "left of Start is the own toy")
	await _key(KEY_ENTER)
	check(_on_picking(), "the picking page again")


func test_a_pad_picks_and_goes_on_and_comes_again() -> void:
	_add_pad_ok()
	if not await _play():
		return
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_A)
	eq(_party().players[0].look.animal, "cat", "A picks")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	check(_on_lobby(), "the lobby")
	await _pad(JOY_BUTTON_A)
	check(_on_setup(), "setup")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	eq(_focus_name(), "Start", "down from the marked card")
	await _pad(JOY_BUTTON_DPAD_LEFT)
	await _pad(JOY_BUTTON_A)
	check(_on_picking(), "the picking page again")
	await _pad(JOY_BUTTON_DPAD_UP)
	eq(_focus_name(), "TabAnimal", "up to the tab")
	await _pad(JOY_BUTTON_DPAD_LEFT)
	await _pad(JOY_BUTTON_DPAD_LEFT)
	eq(_focus_name(), "ChangeName", "left of the first tab is Change name")
