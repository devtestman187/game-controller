## The sounds of the moments away from the race: the winners' firework, the trophy's crowd and the crown's at the end,
## through the real shell. The sounds are tones made here.
extends "res://tests/music_case.gd"

const EffectsGate := preload("res://scripts/party/screens/effects_gate.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const TownState := preload("res://tests/town_state.gd")
const RallyEnd := preload("res://tests/rally_end.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const ShapeGame := preload("res://scripts/party/party_shape_game.gd")

## Each sound's kind, in the order the sounds started.
var _told: Array[String] = []


func _init() -> void:
	super()
	EffectsGate.default_loader = func() -> MusicLoader: return FakeLoader.new()


func _effects() -> EffectsGate:
	return _gate().effects


func _times(kind: String) -> int:
	return _told.count(kind)


## How many of `kind` sound on, once 0.31 s have passed: a fade takes 0.3 s and the tone 1 s.
func _left(kind: StringName) -> int:
	_effects().player.step(0.31)
	return _effects().player.sounding(kind).size()


## A party of `count` in its first game, of the kinds given, with the sounds heard from the card on.
func _in_game(count: int, kinds: Array[int]) -> void:
	players = count
	await _to_card()
	_party().kinds = kinds
	_told.clear()
	_effects().player.started.connect(func(kind: StringName, _path: String) -> void: _told.append(String(kind)))
	await _to_phase(Party.Phase.GAME)
	await _to_driving()


## The game's result by hand: the players in the order given, 0 for a computer car.
func _done(places: Array[int]) -> void:
	var result := Result.new()
	result.kind = _party().kind() as Result.Game
	result.places = places
	check(_party().game_done(result), "the game is taken")
	await _pictures(3)


func _rally_over(places: Array[int] = [1]) -> void:
	# The other game comes next: at the results the party already counts that one.
	await _in_game(1, [Result.Game.RALLY, Result.Game.SHAPE_RACE] as Array[int])
	await _done(places)


## A Shape Race of two sides, played until its match is over: no phone is connected, so both sides count as gone and
## nobody has won. `winner` is then written by hand.
func _shape_over(winner: int) -> void:
	await _in_game(2, [Result.Game.SHAPE_RACE] as Array[int])
	var game_match: Match = page.host.party_host.shape.game_match
	for i in MOST_PICTURES:
		if game_match.phase == Match.Phase.OVER:
			break
		await _pictures(1)
	eq([game_match.boards.size(), game_match.phase], [2, Match.Phase.OVER], "two sides, over")
	game_match.winner = winner
	await _pictures(2)


## From the results to the reward, its town built. A lone player's floor lands at 0.6 + 0.7 = 1.3 s.
func _to_reward() -> void:
	_party().next_step()
	await _pictures(1)
	eq(_party().phase, Party.Phase.REWARD, "the reward")
	TownState.run(page.town.view)
	await settle()


## A party that is over, `points` by seat, the town built and the end's clock in the test's hands.
func _to_end(points: Array[int], floors := 1) -> void:
	await _in_game(points.size(), [Result.Game.RALLY] as Array[int])
	_party().skip()
	await _pictures(1)
	for i in points.size():
		var player := _party().player(i + 1)
		player.points = points[i]
		player.entries.clear()
		for game in floors:
			player.entries.append(Entry.of("", 3))
	await _end_again()


func _end_again() -> void:
	_party().end_party()
	await _pictures(1)
	page.ending.set_process(false)
	TownState.run(page.town.view)
	await settle()


func _advance(seconds: float) -> void:
	page.ending.advance(seconds)
	await settle()


## The end page drawn for `seconds`, a picture every 100 ms, as a screen would.
func _watch(seconds: float) -> void:
	for i in roundi(seconds / 0.1):
		await _advance(0.1)


func _rockets() -> int:
	return _times("firework") + _times("firework_finale")


func test_a_rally_s_winner_has_one_firework() -> void:
	await _in_game(1, [Result.Game.RALLY, Result.Game.SHAPE_RACE] as Array[int])
	eq(_times("firework"), 0, "still driving")
	await _done([1])
	eq(_times("firework"), 1, "the winner is shown")
	await _pictures(5)
	eq(_times("firework"), 1, "once")
	eq(_times("firework_finale"), 0, "no finale")


## The results name nobody then.
func test_a_computer_car_that_wins_has_none() -> void:
	await _rally_over([0, 1])
	eq(_times("firework"), 0, "nobody is shown as winner")


func test_a_finished_shape_race_has_one_firework_and_none_again_at_its_results() -> void:
	await _shape_over(0)
	eq(_times("firework"), 1, "the winners cheer")
	await _to_phase(Party.Phase.RESULTS)
	eq(_times("firework"), 1, "once a game, also with two winners")


## Its board, pieces and pictures would otherwise stay in memory until the next Shape Race is won.
func test_a_cheered_shape_race_is_let_go_once_the_party_goes_on() -> void:
	await _shape_over(0)
	eq(_times("firework"), 1, "cheered")
	var finished: WeakRef = weakref(page.host.party_host.shape.game_match)
	await _to_phase(Party.Phase.RESULTS)
	check(finished.get_ref() != null, "on the screen under the results")
	_party().next_step()
	await _pictures(3)
	eq(finished.get_ref(), null, "the finished match")


func test_a_race_with_an_ending_is_let_go_once_the_party_goes_on() -> void:
	await _in_game(1, [Result.Game.RALLY, Result.Game.SHAPE_RACE] as Array[int])
	var finished: WeakRef = weakref(page.host.party_host.race.session)
	var places: Array[int] = [1]
	await RallyEnd.in_order(page.host.party_host.race, places, _pictures.bind(1))
	# The party has one player; the computer's cars come home by the last call.
	await _to_phase(Party.Phase.RESULTS)
	check(finished.get_ref() != null, "on the screen under the results")
	_party().next_step()
	await _pictures(3)
	eq(finished.get_ref(), null, "the finished race")


func test_a_shape_race_nobody_wins_has_none() -> void:
	await _shape_over(Match.NOBODY)
	await _to_phase(Party.Phase.RESULTS)
	eq(_times("firework"), 0, "a draw")


## Both boards full in the same step: a draw by the rules, and two finished pictures to cheer.
func test_two_pictures_finished_at_once_have_one_firework() -> void:
	await _shape_over(Match.NOBODY)
	page.host.party_host.shape.game_match.why = Match.Why.FULL_BOARD
	await _pictures(3)
	eq(_times("firework"), 1, "once")
	await _to_phase(Party.Phase.RESULTS)
	eq(_times("firework"), 1, "and none again")


## Each game has its own winner's firework and its own trophy.
func test_the_second_game_of_a_party_has_its_firework_and_trophy_too() -> void:
	await _in_game(1, [Result.Game.RALLY, Result.Game.RALLY] as Array[int])
	for game in 2:
		if game > 0:
			# From the reward to the board, and from the board to the next round's card.
			for step in 2:
				_party().next_step()
				await _pictures(1)
			await _to_phase(Party.Phase.GAME)
			await _to_driving()
		await _done([1])
		eq(_times("firework"), game + 1, "firework of game %d" % (game + 1))
		await _to_reward()
		for i in MOST_PICTURES:
			if _party().reward_ms >= 1400:
				break
			await _pictures(1)
		eq(_times("crowd_trophy"), game + 1, "trophy of game %d" % (game + 1))


func test_the_trophy_s_crowd_comes_as_the_floor_lands_and_once() -> void:
	await _rally_over()
	await _to_reward()
	# 1.2 s: still 0.1 s above its place.
	while _party().reward_ms < 1200:
		await _pictures(1)
	eq(_times("crowd_trophy"), 0, "still coming down")
	while _party().reward_ms < 1400:
		await _pictures(1)
	eq(_times("crowd_trophy"), 1, "landed")
	await _pictures(10)
	eq(_times("crowd_trophy"), 1, "once")


func test_a_moment_skipped_before_the_landing_has_no_trophy_crowd() -> void:
	await _rally_over()
	await _to_reward()
	_party().next_step()
	await _pictures(30)
	eq(_times("crowd_trophy"), 0, "never landed")


## The one player was away: a floor, but no prize.
func test_a_moment_nobody_won_has_no_trophy_crowd() -> void:
	await _in_game(1, [Result.Game.RALLY] as Array[int])
	var result := Result.new()
	result.places = [1]
	result.away = [1]
	check(_party().game_done(result), "the game is taken")
	await _pictures(3)
	await _to_reward()
	await _pictures(40)
	eq(_times("crowd_trophy"), 0, "no prize")


func test_the_crown_s_crowd_comes_as_the_crown_sits_and_the_rockets_after_it() -> void:
	await _to_end([5, 2] as Array[int])
	# The crown sits at 0.6 + 1.2 = 1.8 s, and the first rocket leaves then.
	await _watch(1.6)
	eq(_times("crowd_crown") + _rockets(), 0, "the crown is on its way")
	await _watch(0.3)
	eq(_times("crowd_crown"), 1, "it sits")
	eq(_rockets(), 1, "the first rocket leaves")
	# The others leave 0.4, 1.3, 2.5 and 2.9 s after it, and the four of the finale at 3.9 s.
	await _watch(5.0)
	eq([_times("crowd_crown"), _times("firework"), _times("firework_finale")], [1, 5, 1], "once each")


func test_an_end_page_opened_again_does_not_play_them_again() -> void:
	await _to_end([5, 2] as Array[int])
	await _watch(6.0)
	# Nothing the game does reopens it within one end; the page is taken down by hand.
	page._points.close_end()
	await _pictures(1)
	page.ending.set_process(false)
	TownState.run(page.town.view)
	await _watch(6.0)
	eq([_times("crowd_crown"), _rockets()], [1, 6], "once for this end")


func test_the_next_party_s_end_plays_them_again() -> void:
	await _to_end([5, 2] as Array[int])
	await _watch(6.0)
	check(Asks.take(_party(), Party.SCREEN, Asks.What.AGAIN, _party().turn), "again")
	await _pictures(1)
	eq(_left(&"crowd_crown") + _left(&"firework") + _left(&"firework_finale"), 0, "gone with the page")
	_party().player(1).points = 5
	await _end_again()
	await _watch(6.0)
	eq([_times("crowd_crown"), _rockets()], [2, 12], "the next end")


## Alone, a tower that did not reach the crown's height gets neither.
func test_an_end_without_a_crown_has_neither() -> void:
	await _to_end([0] as Array[int], 0)
	await _watch(4.0)
	eq(_times("crowd_crown") + _rockets(), 0, "no crown, no fireworks")


func test_leaving_the_results_takes_the_firework_along() -> void:
	await _rally_over()
	eq(_effects().player.sounding(&"firework").size(), 1, "sounding")
	_party().next_step()
	await _pictures(1)
	eq(_left(&"firework"), 0, "faded out with its page")


func test_leaving_the_party_stops_the_moment_s_sounds() -> void:
	await _to_end([5, 2] as Array[int])
	await _watch(2.0)
	check(not _effects().player.sounding(&"firework").is_empty(), "sounding")
	page.go_back()
	await settle()
	check(page.host == null, "on the title")
	eq(_effects().player.sounding(&"firework").size() + _effects().player.sounding(&"crowd_crown").size(), 0, "stopped")


func test_a_phone_that_joined_and_sounds_at_nothing_hear_no_moment() -> void:
	Choices.current().sounds = 0
	await _rally_over()
	Choices.current().sounds = 60
	await _pictures(3)
	eq(_times("firework"), 0, "off then, and nothing late")


func test_results_without_a_result_are_no_crash() -> void:
	await _rally_over()
	# Nothing in the game gets here; the pages ask for the result in every picture, so it is taken away by hand.
	_party().last_result = null
	_effects().follow(page.host, false, true, 60)
	var piece := MusicGate.piece_of(_party(), Choices.current(), MusicList.shared())
	check(piece != null, "a piece still plays")


## A finished picture brings the celebration, whose rockets leave 1.48, 2.1 and 2.72 s into it.
func test_a_celebrated_shape_race_is_heard_rocket_by_rocket() -> void:
	await _in_game(2, [Result.Game.SHAPE_RACE] as Array[int])
	var shape: ShapeGame = page.host.party_host.shape
	var board := shape.game_match.boards[0]
	for i in board.lies.size():
		board.lies[i].state = Lie.State.LOCKED
		board.lies[i].slot = i
		board.lies[i].pos = board.target_at(i)
		board.lies[i].angle_deg = board.puzzle.pieces[i].target_angle_deg
		board.placed_order.append(i)
	# The match sees it on its first step, once the count has run out.
	for i in MOST_PICTURES:
		if shape.game_match.phase == Match.Phase.OVER:
			break
		# No phone is connected: without this the match waits for its sides and ends them as gone.
		shape.game_match.come_back(0)
		shape.game_match.come_back(1)
		await _pictures(1)
	eq([shape.game_match.why, _times("firework")], [Match.Why.FULL_BOARD, 0], "finished, no rocket yet")
	# One at a time: the sounds follow once a frame, and several pictures to a frame are a stall.
	for i in 35:
		await _pictures(1)
	eq(_told.filter(func(kind: String) -> bool: return kind.begins_with("firework")),
		["firework", "firework_crackle", "firework_rain"] as Array[String], "the three, in order")


## Won while the sounds are held: the firework comes after the pause, once, with the finished match still on the screen.
func test_a_shape_race_won_in_a_pause_is_heard_after_it() -> void:
	await _in_game(2, [Result.Game.SHAPE_RACE] as Array[int])
	var game_match: Match = page.host.party_host.shape.game_match
	# No picture is drawn between the winning step and the pause, as when both land in one.
	for i in MOST_PICTURES:
		if game_match.phase == Match.Phase.OVER:
			break
		page.host.picture(FRAME_MS)
	eq(game_match.phase, Match.Phase.OVER, "over")
	game_match.winner = 0
	if not await _paused_by(Party.SCREEN):
		return
	await _pictures(3)
	eq(_times("firework"), 0, "held")
	check(Asks.take(_party(), Party.SCREEN, Asks.What.GO_ON, _party().turn), "going on")
	await _pictures(2)
	eq(_times("firework"), 1, "after the pause")
	await _to_phase(Party.Phase.RESULTS)
	eq(_times("firework"), 1, "once")
