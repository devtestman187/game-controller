## Random taps on whatever buttons show, each a real press on the button's place: a party with two phones, and one
## alone with both games. Nothing is skipped that no tap skipped, a press is only swallowed by a Pause in front of it,
## and the party can still be played to its end.
extends "res://tests/party_whole_case.gd"

const Round := preload("res://scripts/shape/shape_round.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Result := preload("res://scripts/party/party_result.gd")
const PausePage := preload("res://scripts/party/screens/pause_page.gd")

const TAPS := 200
const WAIT_ONE_IN := 6
## Past a card's 3 s.
const WAIT_PICTURES := 35
const PLAY_OUT_EVERY := 40
## A skip that a press asked for is heard within this many taps.
const SKIP_HEARD_TAPS := 2
## Far more turns than a seven-game party needs when only the way on is pressed.
const MOST_WAY_ON := 400
## One picture of the Shape Race, within the round's longest step.
const SHAPE_FRAME_S := 0.05
## 4 s, past the Shape Race's own count of 3 s.
const SHAPE_COUNT_PICTURES := 80
## 10 s of a Rally a turn: More's taps may have asked for its longest, slowest race.
const RACE_PICTURES := 100
## 0.5 s into the ending, before a press may skip it.
const ENDING_PICTURES := 11
## The buttons that leave hosting or the join for good: with one of them pressed there is no party to reach an end.
const LEAVING: Array[String] = ["LeaveJoin"]

var _rng := RandomNumberGenerator.new()
var _tapped := 0
var _skip_taps_ago := 1000
var _skips := 0
var _games := 0
var _endings_paused := 0
var _swallowed: Array[String] = []
var _unasked: Array[String] = []
var _phases := {}


func test_random_taps_on_both_sides_never_stick() -> void:
	await open_big()
	await add_phone("Mia")
	await add_phone("Leo")
	for phone in phones:
		await press(phone, "ImReady")
	await start_three_games()
	await _random_taps(1224)
	await _to_the_end()


func test_random_taps_alone_pause_the_shape_races_ending() -> void:
	NameFile.new().keep("Mia")
	big = await _page(Page.Kind.PHONE, PHONE_SIZE)
	await press(big, "Play")
	big.host.set_process(false)
	big.host.party_host.options.laps = 1
	big.host.party_host.options.car_speed = 5.0
	await press(big, "Short")
	await press(big, "Start")
	# Shape Race first: the taps then start from a Pause over its ending.
	var first: Array[int] = [Result.Game.SHAPE_RACE, Result.Game.RALLY]
	party().kinds = first
	await to_phase(Party.Phase.GAME)
	await _pause_an_ending()
	eq(_endings_paused, 1, "Pause was hit during a Shape Race's ending")
	await _random_taps(1225)
	await _to_the_end()


func _random_taps(seed_value: int) -> void:
	_rng.seed = seed_value
	_games = party().games_played
	for i in TAPS:
		# More's taps may ask for long, slow races; the next one is one quick lap again, for the test's time.
		big.host.party_host.options.laps = 1
		big.host.party_host.options.car_speed = 5.0
		# A few times the game under way is seen through, so that results and their pages are tapped too.
		if i % PLAY_OUT_EVERY == PLAY_OUT_EVERY - 1:
			await _play_out()
		# Now and then nobody presses for a while, so that cards run out and games get under way.
		if _rng.randi() % WAIT_ONE_IN == 0:
			pictures(WAIT_PICTURES)
			_shape_frames(WAIT_PICTURES * 2)
		var buttons := _buttons()
		if buttons.is_empty():
			pictures(10)
		else:
			await _tap_one(buttons[_rng.randi() % buttons.size()])
		await _a_turn()
	print("NUMBER random taps: %d pressed, %d games skipped, %d endings paused, phases %s" % [
		_tapped, _skips, _endings_paused, _phases.keys()])
	check(_tapped > TAPS / 2, "most turns had a button: %d" % _tapped)
	eq(_swallowed, [] as Array[String], "presses that reached nothing")
	eq(_unasked, [] as Array[String], "games skipped that nobody skipped")


func _tap_one(button: Button) -> void:
	var node_name := str(button.name)
	var covered := _under_a_pause(button)
	_tapped += 1
	if node_name == "Skip":
		_skip_taps_ago = 0
	var took: bool = await tap(button)
	if not took and not covered:
		_swallowed.append("tap %d: %s" % [_tapped, node_name])


## A button showing behind a Pause takes no press, and should not.
func _under_a_pause(button: Button) -> bool:
	for page: Page in [big] + phones:
		for node: Node in page.find_children("*", "Control", true, false):
			if is_instance_of(node, PausePage) and (node as Control).is_visible_in_tree():
				if node.get_viewport() == button.get_viewport() and not node.is_ancestor_of(button):
					return true
	return false


## What was tapped is heard, the pages follow, and a game that went by without a result is looked into.
func _a_turn() -> void:
	await tree.process_frame
	OS.delay_msec(LINE_MS)
	pictures(HEARD_PICTURES)
	_shape_frames(4)
	_phases[party().phase] = true
	var now := party().games_played
	if now > _games and party().phase != Party.Phase.RESULTS:
		# Only a result goes through the results page; without one the game was skipped.
		if _had_result():
			pass
		elif _skip_taps_ago < SKIP_HEARD_TAPS:
			_skips += 1
		else:
			_unasked.append("after tap %d: game %d, %s" % [_tapped, now, Party.Phase.keys()[party().phase]])
	_games = now
	_skip_taps_ago += 1


## A result gives gains; a skip clears them.
func _had_result() -> bool:
	return party().last_result != null


func _shape_frames(count: int) -> void:
	if big.shape == null:
		return
	big.shape.set_process(false)
	for i in count:
		if big.shape == null:
			return
		big.shape._process(SHAPE_FRAME_S)


## No button solves a puzzle, so the round is set finished, and Pause is hit in its ending.
func _pause_an_ending() -> void:
	check(big.shape != null, "the Shape Race")
	if big.shape == null:
		return
	# Past its own count.
	_shape_frames(SHAPE_COUNT_PICTURES)
	eq(big.shape.flow.screen, Flow.Screen.PLAY, "playing")
	big.shape.game.phase = Round.Phase.FINISHED
	_shape_frames(ENDING_PICTURES)
	eq(big.shape.flow.screen, Flow.Screen.ENDING, "in the ending")
	# No Pause button shows over the ending, so the device's own Back opens it.
	check(seen(big, "BackFromPuzzle") == null, "no button over the ending")
	big.go_back()
	await settle()
	check(big.pause != null, "Pause is open over the ending")
	_endings_paused += 1


## Only the way on is pressed until the next results, or the end.
func _play_out() -> void:
	for i in MOST_WAY_ON:
		if party().phase in [Party.Phase.RESULTS, Party.Phase.END]:
			break
		await _step_on()
		_games = party().games_played


## One press on the way on, or time where the party goes on by itself.
func _step_on() -> void:
	var way := _way_on()
	if way != null:
		await tap(way)
	elif party().phase == Party.Phase.GAME and big.shape != null:
		if big.shape.flow.screen == Flow.Screen.PLAY:
			big.shape.game.phase = Round.Phase.FINISHED
		_shape_frames(20)
	else:
		pictures(RACE_PICTURES)
	await tree.process_frame
	OS.delay_msec(LINE_MS)
	pictures(HEARD_PICTURES)
	_shape_frames(4)


## Only the way on is pressed, never Skip or End: the party gets to its end page.
func _to_the_end() -> void:
	var played := {}
	for i in MOST_WAY_ON:
		if party().phase == Party.Phase.END:
			break
		await _step_on()
		played[party().phase] = true
	eq(party().phase, Party.Phase.END, "the party reaches its end, through %s, paused=%s, pause page=%s, laps=%d, speed=%.1f, here=%s" % [
		played.keys(), party().paused, big.pause != null, big.host.party_host.options.laps,
		big.host.party_host.options.car_speed, party().players.map(func(p: RefCounted) -> bool: return p.get("here"))])
	await heard()
	check(big.ending != null and big.ending.is_visible_in_tree(), "the end page")


## The one button that takes the party on from here, or null when it goes on by itself.
func _way_on() -> Button:
	if big.pause != null:
		return big.pause.no if big.pause.no.visible else big.pause.keep
	if big.results_page != null and party().phase == Party.Phase.RESULTS:
		return big.results_page.next
	if big.board != null and party().phase == Party.Phase.BOARD:
		return big.board.next
	if party().phase == Party.Phase.LOBBY:
		# More stands in front of the setup, and its Back leaves only More.
		return seen(big, "Back" if seen(big, "Normal") != null else "Start") as Button
	return null


## Every button that shows and can be pressed, on all devices, but the ones that leave for good.
func _buttons() -> Array[Button]:
	var out: Array[Button] = []
	for page: Page in [big] + phones:
		for node: Node in page.find_children("*", "Button", true, false):
			var button := node as Button
			if not button.is_visible_in_tree() or button.disabled or button.is_queued_for_deletion():
				continue
			var leaves := str(button.name) in LEAVING or (button.name == "Back" and party().phase == Party.Phase.LOBBY)
			if not leaves:
				out.append(button)
	return out
