## The big screen's lobby "Settings" opens the title's Settings page over the open party: what it covers, how it comes
## back (finger, remote, keyboard), what the choice there changes, and what a leader's start does to it.
extends "res://tests/party_whole_case.gd"

const Start := preload("res://scripts/start.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const State := preload("res://tests/town_state.gd")

## Color 7, first as everyone sees it and then in the blue-yellow set, from the approved list.
const GREEN := 7
const GREEN_BEFORE := "#2a8448"
const GREEN_AFTER := "#52f278"


func unmount() -> void:
	super()
	HostPage.default_port = 0


func _button(node_name: String) -> Button:
	return seen(big, node_name) as Button


func _focused() -> String:
	var held := big.get_viewport().gui_get_focus_owner()
	return str(held.name) if held != null else "(none)"


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		big.get_viewport().push_input(e)
	await settle()


func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		big.get_viewport().push_input(e)
	await settle()


## A finger on a button of the page in front, after its wait.
func _finger_on(node_name: String) -> bool:
	var button := _button(node_name)
	if button == null:
		check(false, "no " + node_name)
		return false
	var took := await tap(button)
	await settle()
	return took


func _page_open() -> bool:
	return big.settings.page != null and big.settings.page.is_visible_in_tree()


## The empty stand on Mia's lot, the first, in their color.
func _stand() -> Node:
	return big.town.view.get_node("Built/Lot0/Reward0")


func _town_put_away() -> bool:
	return not big.town.view.is_inside_tree()


func _check_back_in_lobby(how: String) -> void:
	check(big.settings.page == null, "Settings is closed after " + how)
	check(big.lobby.is_visible_in_tree(), "the lobby is back after " + how)
	eq(_focused(), "Settings", "focus after " + how)
	check(not _town_put_away(), "the town is back after " + how)
	eq(big.lobby.shows_town, true, "the lobby shows the town after " + how)


func test_a_finger_opens_settings_over_the_open_party_and_back_returns() -> void:
	await open_big()
	await add_phone("Mia")
	var code := big.host.code()
	var games := party()
	check(not _town_put_away(), "the town is out in the lobby")
	check(await _finger_on("Settings"), "Settings takes a finger")
	check(_page_open(), "the Settings page")
	check(_button("color_help_2") != null, "with Colorblind mode")
	check(not big.lobby.is_visible_in_tree() and not big.title.is_visible_in_tree(), "it covers lobby and title")
	check(_town_put_away(), "the town is put away under it")
	await add_phone("Leo")
	check(_page_open(), "still open while a phone joins")
	check(not big.lobby.is_visible_in_tree(), "the lobby stays covered as the party steps")
	check(_town_put_away(), "and its town put away")
	eq([party() == games, big.host.code(), party().players.size()], [true, code, 2], "the party, its code, both in")
	check(await _finger_on("Back"), "Back takes a finger")
	_check_back_in_lobby("Back")
	eq([party() == games, big.host.code(), party().players.size()], [true, code, 2], "the party after")


func test_the_lobby_that_comes_back_takes_no_press_at_once() -> void:
	await open_big()
	await _finger_on("Settings")
	await _finger_on("Back")
	await _key(KEY_ENTER)
	check(big.settings.page == null, "OK right after coming back does nothing")
	past_fresh(big.lobby)
	await _key(KEY_ENTER)
	check(_page_open(), "OK after the wait")


func test_a_remote_opens_settings_and_its_back_returns_on_a_tv() -> void:
	await open_big(Page.Kind.TV)
	# The app's start (start.gd) makes the pad's A an OK; the party page alone does not.
	var ok := InputEventJoypadButton.new()
	ok.button_index = JOY_BUTTON_A
	if not InputMap.action_has_event("ui_accept", ok):
		InputMap.action_add_event("ui_accept", ok)
	past_fresh(big.lobby)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	eq(_focused(), "Settings", "the first arrow")
	await _pad(JOY_BUTTON_A)
	check(_page_open(), "the remote's OK")
	check(big.go_back(), "the remote's Back is used")
	await settle()
	_check_back_in_lobby("the remote's Back")
	check(big.go_back(), "the next Back leaves the lobby")
	await settle()
	eq(big.host, null, "the party is closed only then")


func test_enter_opens_settings_and_escape_returns() -> void:
	var start := (load("res://scenes/start.tscn") as PackedScene).instantiate() as Start
	start.args = PackedStringArray()
	# A Back that runs out of pages would quit the test run.
	start.quit_app = func() -> void: pass
	await mount(start, BIG_SIZE)
	await settle()
	start.open("party")
	big = start.current as Page
	await settle()
	if big.host == null:
		big.title.main.pressed.emit()
		await settle()
	big.host.set_process(false)
	var code := big.host.code()
	past_fresh(big.lobby)
	big.lobby.focus_settings()
	await _key(KEY_ENTER)
	check(_page_open(), "Enter")
	past_fresh(big.settings.page)
	await _key(KEY_ESCAPE)
	_check_back_in_lobby("Escape")
	eq(big.host.code(), code, "the same party")


func test_colorblind_mode_reaches_the_phones_at_once_and_the_town_stands_in_it() -> void:
	await open_big()
	var phone := await add_phone("Mia")
	party().players[0].look.color = GREEN
	await heard()
	State.run(big.town.view)
	check(State.painted(_stand(), Color(GREEN_BEFORE)), "Mia's green before")
	await _finger_on("Settings")
	await push(_button("color_help_2"), "color_help_2")
	eq(phone.joining.phone.player.client.party().colors, 2, "told while Settings is open")
	await _finger_on("Back")
	eq((big.lobby.get_node("Lawn") as CanvasItem).modulate.a, 0.0, "no lawn over the town that comes back")
	await heard()
	State.run(big.town.view)
	check(State.painted(_stand(), Color(GREEN_AFTER)), "the new green")
	check(not State.painted(_stand(), Color(GREEN_BEFORE)), "none of the old green")


func test_a_leaders_start_closes_settings_and_the_party_starts() -> void:
	await open_big()
	var phone := await add_phone("Mia")
	await press(phone, "ImReady")
	await _finger_on("Settings")
	check(_page_open(), "open")
	await press(phone, "Start")
	await to_phase(Party.Phase.CARD)
	check(big.settings.page == null, "Settings is closed")
	check(big.card != null and big.card.is_visible_in_tree(), "the card is on the screen")
	check(not big.lobby.is_visible_in_tree(), "the lobby stays covered")
	check(_town_put_away(), "the town is put away for get ready")


func test_a_device_that_cannot_host_has_the_page_too() -> void:
	var holder := TCPServer.new()
	eq(holder.listen(0, LOOPBACK), OK, "port held")
	HostPage.default_port = holder.get_local_port()
	big = await _page(Page.Kind.BIG, BIG_SIZE)
	big.title.main.pressed.emit()
	await settle()
	check(big.host != null and big.host.problem() != "", "cannot host")
	check(await _finger_on("Settings"), "Settings takes a finger")
	check(_page_open(), "the page")
	await _finger_on("Back")
	check(big.settings.page == null and big.lobby.is_visible_in_tree(), "the lobby again")
	eq(_focused(), "Settings", "focus")
	holder.stop()
