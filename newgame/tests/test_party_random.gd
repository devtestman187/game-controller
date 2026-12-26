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
## The phases that may follow each one while only the way on is pressed: a game's, in their order.
const WAY_ON_NEXT: Dictionary[Party.Phase, Array] = {
	Party.Phase.LOBBY: [Party.Phase.GOAL],
	Party.Phase.GOAL: [Party.Phase.CARD],
	Party.Phase.CARD: [Party.Phase.GAME],
	Party.Phase.GAME: [Party.Phase.RESULTS],
	Party.Phase.RESULTS: [Party.Phase.REWARD, Party.Phase.BOARD, Party.Phase.END],
	Party.Phase.REWARD: [Party.Phase.BOARD, Party.Phase.END],
	Party.Phase.BOARD: [Party.Phase.CARD],
	Party.Phase.END: [],
}

var _rng := RandomNumberGenerator.new()
var _tapped := 0
var _skip_taps_ago := 1000
var _skips := 0
var _games := 0
var _endings_paused := 0
var _swallowed: Array[String] = []
var _pierced: Array[String] = []
var _unasked: Array[String] = []
var _phases := {}
## Set while only the way on is pressed: every change of phase is then held to WAY_ON_NEXT.
var _watching := false
var _seen_phase := Party.Phase.LOBBY
var _seen_games := 0
var _jumps: Array[String] = []


## Looked at after every picture, so that no phase goes by between two presses unseen.
func tick(delta_ms: int) -> void:
	super(delta_ms)
	_watch()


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
	await press(big, "Done")
	await press(big, "Start")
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
	for phase: Party.Phase in [Party.Phase.CARD, Party.Phase.GAME, Party.Phase.RESULTS, Party.Phase.BOARD]:
		check(_phases.has(phase), "the taps came to %s" % Party.Phase.keys()[phase])
	check(_tapped > TAPS / 2, "most turns had a button: %d" % _tapped)
	eq(_swallowed, [] as Array[String], "presses that reached nothing")
	eq(_pierced, [] as Array[String], "presses that went through a Pause")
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
	if took and covered:
		_pierced.append("tap %d: %s" % [_tapped, node_name])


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
	_start_watching()
	for i in MOST_WAY_ON:
		if party().phase in [Party.Phase.RESULTS, Party.Phase.END]:
			break
		await _step_on()
		_games = party().games_played
	_watching = false


func _start_watching() -> void:
	_seen_phase = party().phase
	_seen_games = party().games_played
	_watching = true


## A game is counted only as its results come up, and every phase is passed through in its order; only a skip that the
## last tap asked for, heard late, may break that.
func _watch() -> void:
	if not _watching:
		return
	var now := party().phase
	var games := party().games_played
	if now == _seen_phase and games == _seen_games:
		return
	var counted := 1 if _seen_phase == Party.Phase.GAME and now == Party.Phase.RESULTS else 0
	var in_order: bool = now == _seen_phase or now in WAY_ON_NEXT[_seen_phase]
	if not (in_order and games - _seen_games == counted) and _skip_taps_ago >= SKIP_HEARD_TAPS:
		_jumps.append("after tap %d: %s with %d games to %s with %d" % [
			_tapped, Party.Phase.keys()[_seen_phase], _seen_games, Party.Phase.keys()[now], games])
	_seen_phase = now
	_seen_games = games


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
	_watch()
	_skip_taps_ago += 1


## Only the way on is pressed, never Skip or End: the party gets to its end page.
func _to_the_end() -> void:
	var played := {}
	_start_watching()
	for i in MOST_WAY_ON:
		if party().phase == Party.Phase.END:
			break
		await _step_on()
		played[party().phase] = true
	_watching = false
	eq(_jumps, [] as Array[String], "phases jumped past on the way on")
	eq(party().phase, Party.Phase.END, "the party reaches its end, through %s, paused=%s, pause page=%s, laps=%d, speed=%.1f, here=%s" % [
		played.keys(), party().paused, big.pause != null, big.host.party_host.options.laps,
		big.host.party_host.options.car_speed, party().players.map(func(p: RefCounted) -> bool: return p.get("here"))])
	await heard()
	check(big.ending != null and big.ending.is_visible_in_tree(), "the end page")
	for phone in phones:
		check(phone.joining.phone.pages.ended.is_visible_in_tree(), "the end on a phone")


## The one button that takes the party on from here, or null when it goes on by itself.
func _way_on() -> Button:
	if big.pause != null:
		return big.pause.no if big.pause.no.visible else big.pause.keep
	if big.goal != null and party().phase == Party.Phase.GOAL:
		return big.goal.go_on
	if big.results_page != null and party().phase == Party.Phase.RESULTS:
		return big.results_page.next
	if big.reward != null and party().phase == Party.Phase.REWARD:
		return big.reward.go_on
	if big.board != null and party().phase == Party.Phase.BOARD:
		return big.board.next
	if party().phase == Party.Phase.LOBBY:
		# The picking page, or the name page over it, that a tap on the own toy brought up goes on with Done.
		if seen(big, "Done") != null:
			return seen(big, "Done") as Button
		# More stands in front of the setup, and its Back leaves only More; Settings' Back likewise only Settings.
		var over := seen(big, "Normal") != null or big.settings.page != null
		return seen(big, "Back" if over else "Start") as Button
	return null


## Every button that shows and can be pressed, on all devices, but the ones that leave for good.
func _buttons() -> Array[Button]:
	var out: Array[Button] = []
	for page: Page in [big] + phones:
		for node: Node in page.find_children("*", "Button", true, false):
			var button := node as Button
			if not button.is_visible_in_tree() or button.disabled or button.is_queued_for_deletion():
				continue
			var settings_back := big.settings.page != null and big.settings.page.is_ancestor_of(button)
			var leaves := str(button.name) in LEAVING \
					or (button.name == "Back" and party().phase == Party.Phase.LOBBY and not settings_back)
			if not leaves:
				out.append(button)
	return out
