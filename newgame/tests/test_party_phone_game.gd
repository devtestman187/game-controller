## The phone's pages on the card and in the game, against a real party host over loopback: the small get-ready card,
## today's race controls with a small "Pause" that doesn't steer, and a held finger let go when the page changes.
extends "res://tests/party_link_case.gd"

const Shell := preload("res://scripts/party/screens/party_page.gd")
const PhonePage := preload("res://scripts/party/screens/phone_page.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const Readability := preload("res://tests/readability.gd")

const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
## The card lasts 3 s: 40 pictures of 100 ms are past it.
const CARD_PICTURES := 40

var shell: Shell
var other: JoinClient


func tick(delta_ms: int) -> void:
	super(delta_ms)
	if shell != null and shell.joining.phone != null:
		shell.joining.phone.player.picture(delta_ms)


func unmount() -> void:
	super()
	# The readability test mounts anew within one test, and the freed phones must not be closed twice.
	phones.clear()
	shell = null
	other = null
	SavedJson.remove(NameFile.default_path)


func _frames() -> void:
	for i in 3:
		await tree.process_frame


func _heard() -> void:
	settle()
	await _frames()


func _phone() -> PhonePage:
	return shell.joining.phone


## The node of this name that can be seen, or null.
func _seen(node_name: String) -> Control:
	for node: Node in shell.find_children(node_name, "", true, false):
		var control := node as Control
		if control != null and control.is_visible_in_tree() and not control.is_queued_for_deletion():
			return control
	return null


func _words(node_name: String) -> String:
	var node := _seen(node_name)
	return "" if node == null else str(node.get("text"))


## The leading phone in the lobby of a party of `games`, with another phone beside it so that the party goes on.
func _in_lobby(screen: Array = SCREENS[0], games := 5) -> void:
	NameFile.new().keep("Mia")
	open_room(0)
	hosting.party.length = games
	shell = Shell.new()
	shell.kind = Shell.Kind.PHONE
	shell.safe = screen[1]
	await mount(shell, screen[0])
	await _frames()
	(_seen("Join") as Button).pressed.emit()
	await _frames()
	var player := _phone().player
	player.set_process(false)
	(player.finder as Object).call("say", {"address": LOOPBACK, "port": server.port(), "name": "Den"})
	await _heard()
	player.found_view.code.text = server.code()
	player.found_view.join_button.pressed.emit()
	check(until(func() -> bool: return player.client.party() != null), "the party is told")
	other = join_phone("Leo")
	await _heard()


func _to_card(screen: Array = SCREENS[0], games := 5) -> void:
	await _in_lobby(screen, games)
	hosting.ask(Asks.What.START, hosting.party.turn)
	await _heard()
	eq(hosting.party.phase, Party.Phase.CARD, "card")


func _to_game(screen: Array = SCREENS[0]) -> void:
	await _to_card(screen)
	settle(CARD_PICTURES)
	await _heard()
	eq(hosting.party.phase, Party.Phase.GAME, "game")
	check(until(func() -> bool: return _phone().player.race.driving()), "the race is told")
	await _frames()


func _skip() -> void:
	hosting.ask(Asks.What.SKIP, hosting.party.turn)
	await _heard()
	check(hosting.party.phase != Party.Phase.GAME, "the game is over")


func _touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = down
	shell.get_viewport().push_input(event)


## The mouse a phone makes of its first finger.
func _mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = down
	shell.get_viewport().push_input(event)


func test_the_card_is_the_big_screens_card_without_its_button() -> void:
	await _to_card()
	eq(_words("Game"), "Game 1 of 5", "which game")
	eq(_words("Kind"), "Rally", "the game")
	eq(_words("GetReady"), "Get ready!", "ready")
	check(_seen("Cars") != null and _seen("Controls") != null, "both pictures")
	check(_seen("PauseCard") == null, "no button on the card")
	check(_seen("ImReady") == null and not _phone().player.play.is_visible_in_tree(), "lobby and play view away")


func test_the_game_is_todays_race_controls_with_a_small_pause() -> void:
	await _to_game()
	check(_phone().player.race.is_visible_in_tree(), "the race controls")
	check(not _phone().player.play.is_visible_in_tree(), "not the play view")
	var pause := _seen("PausePhone") as Button
	eq(_words("PausePhone"), "Pause", "its word")
	check(_seen("LeaveJoin") == null, "no Back in a game")
	check(_seen("GetReady") == null, "the card is away")
	if pause != null:
		var box := pause.get_global_rect()
		var safe: Rect2 = SCREENS[0][1]
		check(box.end.y < safe.size.y * 0.25 and box.position.x > safe.get_center().x, "top right corner %s" % box)
		check(box.size.x < safe.size.x * 0.25, "small %s" % box)


func test_pause_asks_the_party_and_does_not_steer() -> void:
	await _to_game()
	var pause := _seen("PausePhone") as Button
	check(pause != null, "Pause")
	if pause == null:
		return
	var at := pause.get_global_rect().get_center()
	_touch(0, at, true)
	eq(_phone().player.race.x(), 0.0, "a finger on Pause steers nowhere")
	_mouse(at, true)
	_mouse(at, false)
	_touch(0, at, false)
	await _heard()
	eq(hosting.party.paused, true, "paused")


func test_the_phones_back_in_a_game_pauses_and_stays() -> void:
	await _to_game()
	check(shell.go_back(), "Back is used")
	await _heard()
	eq(hosting.party.paused, true, "paused")
	check(_phone() != null and _phone().player.client.state() == JoinClient.State.PLAYING, "still in the party")


func test_a_held_steer_is_let_go_when_the_game_ends() -> void:
	await _to_game()
	var race := _phone().player.race
	_touch(0, Vector2(100, 250), true)
	eq(race.x(), -1.0, "held")
	await _skip()
	eq(race.x(), 0.0, "let go")
	_touch(1, Vector2(850, 250), true)
	eq(race.x(), 0.0, "a covered race page takes no finger")
	_touch(0, Vector2(120, 250), false)
	_touch(1, Vector2(850, 250), false)


func test_a_finger_that_was_steering_presses_nothing_that_appears_under_it() -> void:
	await _to_game()
	# Where the Back comes back once the game is over.
	var at := Vector2(150, 30)
	_touch(0, at, true)
	_mouse(at, true)
	eq(_phone().player.race.x(), -1.0, "steering")
	await _skip()
	var back := _seen("LeaveJoin")
	check(back != null and back.get_global_rect().has_point(at), "Back is under the finger")
	_touch(0, at, false)
	_mouse(at, false)
	await _frames()
	check(_phone() != null and _phone().player.client.state() == JoinClient.State.PLAYING, "still in the party")


func test_a_page_that_is_hidden_is_not_refreshed() -> void:
	await _in_lobby()
	eq([_phone().pages.card.builds, _phone().pages.game.refreshes], [0, 0], "in the lobby")
	var lobby := _phone().lobby.refreshes
	hosting.ask(Asks.What.START, hosting.party.turn)
	await _heard()
	eq([_phone().pages.card.builds, _phone().pages.game.refreshes], [1, 0], "on the card")
	settle(CARD_PICTURES)
	await _heard()
	var game := _phone().pages.game.refreshes
	check(game > 0, "the game page is refreshed")
	eq([_phone().lobby.refreshes, _phone().pages.card.builds], [lobby, 1], "in the game")


func test_the_card_and_the_game_are_readable() -> void:
	for screen: Array in SCREENS:
		for games: int in [5, 1]:
			await _to_card(screen, games)
			var what := "card %d %s" % [games, screen[0]]
			_is_readable(screen, what, 4)
			eq(_words("Game"), "Game 1 of 5" if games == 5 else "Last game! Double points!", what)
			unmount()
		await _to_game(screen)
		# Three chips and Pause.
		_is_readable(screen, "game %s" % screen[0], 4)
		unmount()


func _is_readable(screen: Array, what: String, texts: int) -> void:
	var size_px: Vector2i = screen[0]
	var safe: Rect2 = screen[1]
	var found: Dictionary = Readability.check(shell, Vector2(size_px))
	eq(found.faults, [] as Array[String], what)
	eq(found.seen, texts, what + ": texts")
	for node_name: String in ["Game", "Kind", "GetReady", "Cars", "Controls", "PausePhone", "LeaveJoin"]:
		var node := _seen(node_name)
		if node != null:
			check(safe.grow(0.5).encloses(node.get_global_rect()), "%s: %s outside the safe area" % [what, node_name])
	var back := _seen("LeaveJoin")
	var first := _seen("Game")
	if back != null and first != null:
		check(not back.get_global_rect().intersects(first.get_global_rect()), what + ": Back lies on the first line")
