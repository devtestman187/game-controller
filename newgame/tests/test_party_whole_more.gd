## Alone with both games by the pages' buttons, a phone of another version, no page refresh under a race, and random
## taps on whatever buttons show on both sides.
extends "res://tests/party_whole_case.gd"

const Result := preload("res://scripts/party/party_result.gd")
const Round := preload("res://scripts/shape/shape_round.gd")

const TAPS := 200


func test_alone_three_games_of_both_kinds_reach_the_end() -> void:
	NameFile.new().keep("Mia")
	big = await _page(Page.Kind.PHONE, PHONE_SIZE)
	await press(big, "Play")
	big.host.set_process(false)
	big.host.party_host.options.laps = 1
	big.host.party_host.options.car_speed = 5.0
	await press(big, "Short")
	await press(big, "Start")
	var played: Array[int] = []
	for game_number in 3:
		await to_phase(Party.Phase.GAME)
		played.append(party().kind())
		if party().kind() == Result.Game.SHAPE_RACE:
			await _solve()
		await to_phase(Party.Phase.RESULTS)
		await push(big.results_page.next, "results' Next")
		if game_number < 2:
			await push(big.board.next, "points' Next")
	eq(party().phase, Party.Phase.END, "the end")
	check(big.ending != null and big.ending.is_visible_in_tree(), "the end page")
	check(played.has(Result.Game.SHAPE_RACE) and played.has(Result.Game.RALLY), "both games: %s" % [played])


## No button solves a puzzle: the round is set finished, and its own end card runs out.
func _solve() -> void:
	check(big.shape != null, "the Shape Race")
	if big.shape == null:
		return
	big.shape.set_process(false)
	for i in 80:
		big.shape._process(0.05)
	big.shape.game.phase = Round.Phase.FINISHED
	for i in 600:
		if party().phase != Party.Phase.GAME:
			break
		big.shape._process(0.05)


func test_no_page_is_refreshed_under_a_race() -> void:
	await open_big()
	await add_phone("Mia")
	await add_phone("Leo")
	for phone in phones:
		await press(phone, "ImReady")
	await start_three_games()
	await to_phase(Party.Phase.GAME)
	var before := _refreshes()
	pictures(10)
	await settle()
	eq(party().phase, Party.Phase.GAME, "still racing")
	eq(_refreshes(), before, "no page refreshed")


## The refresh counts of every page that has one, on all devices.
func _refreshes() -> Array[int]:
	var out: Array[int] = []
	for page: Page in [big] + phones:
		for node: Node in page.find_children("*", "Control", true, false):
			if node.get("refreshes") != null:
				out.append(node.get("refreshes"))
	check(not out.is_empty(), "pages with a count")
	return out


func test_random_taps_on_both_sides_never_stick() -> void:
	await open_big()
	await add_phone("Mia")
	await add_phone("Leo")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1224
	var tapped := 0
	var phases := {}
	for i in TAPS:
		var buttons := _buttons()
		if buttons.is_empty():
			pictures(10)
		else:
			var button := buttons[rng.randi() % buttons.size()]
			button.pressed.emit()
			tapped += 1
		await tree.process_frame
		OS.delay_msec(LINE_MS)
		pictures(HEARD_PICTURES)
		if big.host != null:
			phases[party().phase] = true
	print("NUMBER random taps: %d buttons pressed, phases seen %s" % [tapped, phases.keys()])
	await heard()
	check(not _buttons().is_empty() or party().phase in [Party.Phase.CARD, Party.Phase.GAME], "not stuck")


## Every button that shows and can be pressed, on all devices.
func _buttons() -> Array[Button]:
	var out: Array[Button] = []
	for page: Page in [big] + phones:
		for node: Node in page.find_children("*", "Button", true, false):
			var button := node as Button
			if button.is_visible_in_tree() and not button.disabled and not button.is_queued_for_deletion():
				out.append(button)
	return out
