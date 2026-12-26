## A big screen used with a remote alone, through every one of its pages: something visible always has the focus, the
## arrows reach every button that shows, and OK presses it. The pages are changed by OK on their own buttons.
extends "res://tests/party_whole_case.gd"

const PausePage := preload("res://scripts/party/screens/pause_page.gd")

const ARROWS: Array[Key] = [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]


func _view() -> Viewport:
	return big.get_viewport()


func _held() -> Control:
	return _view().gui_get_focus_owner()


func _key(code: Key) -> void:
	past_fresh(big)
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		_view().push_input(event)
	await settle()


## The buttons a player sees and can use: with a Pause open, only its own.
func _showing() -> Array[Button]:
	var out: Array[Button] = []
	for node: Node in big.find_children("*", "Button", true, false):
		var button := node as Button
		if not button.is_visible_in_tree() or button.disabled or button.is_queued_for_deletion():
			continue
		if big.pause != null and not big.pause.is_ancestor_of(button):
			continue
		out.append(button)
	return out


## One page: the focus is on one of its buttons, every one is reached from there by arrows, and OK presses each.
func _walk(at: String) -> void:
	await settle()
	var buttons := _showing()
	var start := _held()
	if buttons.is_empty():
		check(start == null or start.is_visible_in_tree(), at + ": the focus is on nothing hidden")
		return
	check(start != null and buttons.has(start), "%s: the focus starts on a button that shows, got %s" % [at, start])
	if start == null:
		return
	var reached: Array[Control] = [start]
	var next := 0
	while next < reached.size():
		for arrow: Key in ARROWS:
			reached[next].grab_focus()
			await _key(arrow)
			var to := _held()
			check(to != null and to.is_visible_in_tree(), "%s: an arrow from %s keeps the focus in sight" % [
				at, reached[next].name])
			if to != null and not reached.has(to):
				reached.append(to)
		next += 1
	for button in buttons:
		check(reached.has(button), "%s: arrows reach %s" % [at, button.name])
		# An OK on a button the focus cannot take would press another one.
		if reached.has(button):
			await _ok_presses(button, at)
	start.grab_focus()


## OK on the button presses it. What the button does is set aside meanwhile, so the page stays.
func _ok_presses(button: Button, at: String) -> void:
	var kept: Array[Dictionary] = []
	for told: StringName in [&"pressed", &"toggled"]:
		for connection: Dictionary in button.get_signal_connection_list(told):
			kept.append(connection)
			var callable: Callable = connection["callable"]
			button.disconnect(told, callable)
	var was := button.button_pressed
	var presses: Array[int] = [0]
	var count := func() -> void: presses[0] += 1
	button.pressed.connect(count)
	button.grab_focus()
	await _key(KEY_ENTER)
	eq(presses[0], 1, "%s: OK presses %s" % [at, button.name])
	button.pressed.disconnect(count)
	button.set_pressed_no_signal(was)
	for connection in kept:
		var told: Signal = connection["signal"]
		var callable: Callable = connection["callable"]
		var flags: int = connection["flags"]
		told.connect(callable, flags)


## OK on a button the walk has passed: what it does happens.
func _ok(button: Button) -> void:
	check(button != null and button.is_visible_in_tree(), "a button to press")
	if button == null:
		return
	button.grab_focus()
	await _key(KEY_ENTER)
	await heard()


## Back opens Pause, its pages are walked, and Keep playing goes on.
func _walk_the_pause(at: String) -> void:
	big.go_back()
	await settle()
	check(big.pause != null, at + ": Back opens Pause")
	if big.pause == null:
		return
	await _walk(at + " Pause")
	await _ok(big.pause.end)
	await _walk(at + " End party?")
	await _ok(big.pause.no)
	await _walk(at + " Pause again")
	await _ok(big.pause.keep)
	check(big.pause == null, at + ": Keep playing closes it")


## OK at once, with no wait for the page to have been seen.
func _ok_at_once() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.pressed = down
		_view().push_input(event)
	await settle()


func test_a_tv_with_nobody_reaches_settings_and_an_ok_just_after_the_lobby_came_does_nothing() -> void:
	await open_big(Page.Kind.TV)
	var opens: Array[int] = [0]
	big.lobby.settings_chosen.connect(func() -> void: opens[0] += 1)
	check(_held() == null, "nothing focused")
	# Arrows are no presses: the focus moves at once, the OK waits like every first press on a page.
	var arrow := InputEventKey.new()
	arrow.keycode = KEY_DOWN
	arrow.pressed = true
	_view().push_input(arrow)
	await settle()
	check(_held() != null and _held() == seen(big, "Settings"), "the first arrow reaches Settings, got %s" % _held())
	await _ok_at_once()
	eq(opens[0], 0, "the lobby has only just come")
	await _key(KEY_ENTER)
	eq(opens[0], 1, "OK after the page was seen")


func test_a_remote_alone_works_every_page_of_a_tv() -> void:
	await open_big(Page.Kind.TV)
	# No phone pages here: Godot takes the focus from every other page of the window when one of them grabs it, which
	# two devices never do. The players join the party itself.
	for seat: int in [1, 2]:
		party().join(seat, seat)
		party().player(seat).name = ["Mia", "Leo"][seat - 1]
	big.lobby.refresh()
	await heard()
	await _walk("lobby")
	await _ok(seen(big, "Start") as Button)
	await _walk("setup")
	await _ok(seen(big, "More") as Button)
	await _walk("More")
	big.go_back()
	await settle()
	await _walk("setup after More")
	await _ok(seen(big, "Short") as Button)
	await _ok(seen(big, "Start") as Button)
	past_goal(party())
	await heard()
	eq(party().phase, Party.Phase.CARD, "the card")
	await _walk("card")
	await _walk_the_pause("card")
	await _walk_the_game_and_after()


## The first game is raced, the second skipped from Pause, and End party leads to the end page and the lobby.
func _walk_the_game_and_after() -> void:
	# The countdown after Keep playing and the card's own time.
	pictures(70)
	await heard()
	eq(party().phase, Party.Phase.GAME, "the race")
	await _walk("race")
	await _walk_the_pause("race")
	await to_phase(Party.Phase.RESULTS)
	await _walk("results")
	await _walk_the_pause("results")
	await _ok(big.results_page.next)
	eq(party().phase, Party.Phase.REWARD, "the moment")
	await _walk("moment")
	await _walk_the_pause("moment")
	pictures(16)
	await heard()
	await _ok(big.reward.go_on)
	eq(party().phase, Party.Phase.BOARD, "points")
	await _walk("points")
	await _walk_the_pause("points")
	await _ok(big.board.next)
	eq(party().phase, Party.Phase.CARD, "the next card")
	big.go_back()
	await settle()
	await _ok(big.pause.skip)
	eq(party().phase, Party.Phase.BOARD, "Skip this game")
	await _walk("points after a skip")
	big.go_back()
	await settle()
	await _ok(big.pause.end)
	await _ok(big.pause.yes)
	eq(party().phase, Party.Phase.END, "the end")
	await _walk("end")
	await _ok(big.ending.new_party)
	eq(party().phase, Party.Phase.LOBBY, "a new party")
	await _walk("lobby again")
	big.go_back()
	await settle()
	check(big.title != null and big.title.is_visible_in_tree(), "Back from the lobby is the title")
	await _walk("title")
