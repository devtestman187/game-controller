## "Settings" in the lobby of "Play here": it opens over the lobby, comes back with the focus on it, goes when the party
## starts, is walked to by remote and pad, and what was changed there shows on the lobby. Every press is a real one.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Party := preload("res://scripts/party/party.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const AloneToy := preload("res://scripts/party/screens/alone_toy.gd")
const TownState := preload("res://tests/town_state.gd")

const SCREEN := Vector2i(844, 390)

var page: Page


func unmount() -> void:
	super()
	page = null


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


func _focus_name() -> String:
	var at := page.get_viewport().gui_get_focus_owner()
	return "" if at == null else str(at.name)


## "Play", then "Done" on the picking page: the lobby, with a host that only steps when a test says so.
func _lobby() -> bool:
	# A name from the list, so that the name page opens on its grid.
	NameFile.new().keep("Tiger")
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.PHONE
	page.safe = Rect2(Vector2.ZERO, SCREEN)
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	await mount(page, SCREEN)
	await _tap("Play")
	check(page.host != null, "a party")
	if page.host == null:
		return false
	page.host.set_process(false)
	await _tap("Done")
	var up := page.lobby != null and page.lobby.is_visible_in_tree()
	check(up, "the lobby")
	return up


func _settings_open() -> bool:
	return page.settings.page != null and page.settings.page.is_visible_in_tree()


func test_settings_opens_over_the_lobby_and_back_returns_with_the_focus_on_it() -> void:
	if not await _lobby():
		return
	await _tap("Settings")
	check(_settings_open(), "Settings is open")
	check(not page.lobby.visible, "the lobby is under it")
	await _tap("Back")
	check(page.settings.page == null and page.lobby.is_visible_in_tree(), "the lobby again")
	eq(_focus_name(), "Settings", "focus")
	await _tap("Settings")
	past_fresh(page)
	check(page.go_back(), "the system's Back is used")
	await settle()
	check(page.settings.page == null and page.lobby.is_visible_in_tree(), "it closes Settings only")
	eq(_focus_name(), "Settings", "focus after the system's Back")


func test_settings_goes_when_the_party_starts() -> void:
	if not await _lobby():
		return
	await _tap("Settings")
	check(_settings_open(), "Settings is open")
	page.host.party_host.ask(Asks.What.START, page.host.party_host.party.turn)
	past_goal(page.host.party_host.party)
	page.host.picture(100)
	await settle()
	eq(page.host.party_host.party.phase, Party.Phase.CARD, "get ready")
	check(page.settings.page == null, "Settings is gone")
	check(not page.lobby.visible, "and the lobby stays away")


## Settings top left, Back top right, the own toy bottom left, Start at the bottom middle.
func test_arrows_walk_between_settings_back_the_toy_and_start() -> void:
	if not await _lobby():
		return
	eq(_focus_name(), "Start", "at first")
	var steps: Array = [
		[KEY_UP, "Settings"], [KEY_UP, "Settings"], [KEY_LEFT, "Settings"], [KEY_DOWN, "MyHead"],
		[KEY_UP, "Back"], [KEY_LEFT, "Settings"], [KEY_RIGHT, "Back"], [KEY_DOWN, "Start"],
		[KEY_UP, "Settings"], [KEY_DOWN, "MyHead"], [KEY_RIGHT, "Start"], [KEY_LEFT, "MyHead"],
		[KEY_TAB, "Start"], [KEY_TAB, "Settings"], [KEY_TAB, "Back"], [KEY_TAB, "MyHead"],
	]
	for i in steps.size():
		await _key(steps[i][0])
		eq(_focus_name(), steps[i][1], "step %d" % i)


func test_a_pad_goes_from_start_to_settings_and_opens_it() -> void:
	# The app's start (start.gd) makes the pad's A an OK; these tests do not run it.
	var ok := InputEventJoypadButton.new()
	ok.button_index = JOY_BUTTON_A
	ok.device = -1
	if not InputMap.action_has_event("ui_accept", ok):
		InputMap.action_add_event("ui_accept", ok)
	if not await _lobby():
		return
	await _pad(JOY_BUTTON_DPAD_UP)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	eq(_focus_name(), "MyHead", "down from Settings")
	await _pad(JOY_BUTTON_DPAD_UP)
	await _pad(JOY_BUTTON_DPAD_LEFT)
	eq(_focus_name(), "Settings", "and back to it by way of Back")
	await _pad(JOY_BUTTON_A)
	check(_settings_open(), "the pad's A opens it")


func test_a_name_and_a_color_set_changed_in_settings_show_on_the_lobby() -> void:
	if not await _lobby():
		return
	await _tap("Settings")
	await _tap("name_0")
	var field := _seen("NameField") as LineEdit
	check(field != null, "the name field")
	if field == null:
		return
	# Alone the player is number 1.
	eq(field.placeholder_text, "Player 1", "the name without one")
	field.text = "Moon"
	await _tap("Done")
	await _tap("color_help_1")
	await _tap("Back")
	var me: Party.Player = page.host.party_host.party.player(1)
	eq(me.name, "Moon", "the player's name")
	var toy := _seen("MyHead")
	if toy == null:
		check(false, "no toy")
		return
	eq(PlayerColors.active(), 1, "the chosen set")
	var want := Face.paint(PlayerColors.of_set(1, me.look.color), CarParts.worn(me.look.drawn_hat()), false,
		AloneToy.PAINT_TIMES)
	check((toy.get_node("Head") as TextureRect).texture == want, "the toy button is in the new set")
	TownState.run(page.town.view)
	await settle()
	var writing := page.town.view.writing_of(0)
	if writing == null:
		check(false, "no writing on the house")
		return
	eq(str(writing.get_node("Name").get("text")), "Moon", "on the house's foundation")
	var fill := (writing.get_node("Plate") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
	# The plate is the player's color darkened by 0.6, so that white reads on it.
	eq(fill.bg_color, PlayerColors.of_set(1, me.look.color).darkened(0.6), "the writing's plate is in the new set")
