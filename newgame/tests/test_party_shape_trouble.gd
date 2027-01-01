## Trouble in a Shape Race over the real link: phones that go and come back, a whole side or everybody gone, the big
## screen started again, and Pause with "Skip game" on every page of it.
extends "res://tests/party_shape_whole_case.gd"

## 30 s of a whole side away, in pictures of 100 ms.
const AWAY_PICTURES := 300


func test_a_phone_gone_while_sides_are_picked_holds_nothing_up() -> void:
	await to_shape_round(3)
	leave(2)
	shows_on([0, 1], ["teams"])
	go(FRESH_PICTURES)
	tap(0, "ready")
	tap(1, "ready")
	eq(party().phase, Party.Phase.CARD, "the others go on")
	back(2)
	shows(["card"], ["card"], "back on the card")
	to_match()
	shows(["shape"], ["game", "hand"], "and plays")


func test_a_phone_gone_and_back_in_the_count_and_in_the_match() -> void:
	await to_shape_round(2)
	all_ready()
	pictures_to(Party.Phase.GAME)
	for i in MOST_PICTURES:
		if game_match() != null:
			break
		picture()
	check(page.host.party_host.shape.count_left_ms > 0, "in the count")
	leave(1)
	back(1)
	to_match()
	shows(["shape"], ["game", "hand"], "after the count")
	var left := game_match().time_left_s
	leave(1)
	go(20)
	eq(game_match().time_left_s, left, "a whole side is away: the match waits")
	back(1)
	shows(["shape"], ["game", "hand"], "back in the match")
	check(carry(1, 0), "and the hand works")


func test_one_of_a_side_gone_and_the_others_play_on() -> void:
	await to_shape_match(4)
	var left := game_match().time_left_s
	leave(3)
	go(20)
	check(game_match().time_left_s < left, "the clock runs")
	back(3)
	shows(["shape"], ["game", "hand"], "back in the match")


func test_a_phone_gone_and_back_in_the_6_s_ending() -> void:
	await to_shape_match(2)
	var side := side_of(0)
	fill(side, game_match().boards[side].lies.size())
	go(5)
	eq(game_match().phase, Match.Phase.OVER, "the ending")
	leave(1)
	back(1)
	eq(party().phase, Party.Phase.GAME, "still the ending")
	pictures_to(Party.Phase.RESULTS)
	go()
	shows(["shape", "results"], ["results"], "results")
	eq(party().gains.get(player_at(1).number), 1, "gone at the end of the match or not, the losing side gets 1")


func test_a_whole_side_gone_for_30_s_loses() -> void:
	await to_shape_match(2)
	var stays := player_at(0).number
	var goes := player_at(1).number
	leave(1)
	go(AWAY_PICTURES - 20)
	eq(game_match().phase, Match.Phase.PLAYING, "waits")
	go(30)
	eq([game_match().phase, game_match().why], [Match.Phase.OVER, Match.Why.AWAY], "ends")
	pictures_to(Party.Phase.RESULTS)
	go()
	eq([party().gains.get(stays), party().gains.get(goes)], [3, 1], "points")
	says(phones[0].pages.results, "You won!", "who stayed")
	back(1)
	shows(["shape", "results"], ["results"], "the leaver is back")


func test_everybody_gone_in_the_match_pauses_it() -> void:
	await to_shape_match(2)
	leave(0)
	leave(1)
	go()
	check(party().paused, "the party pauses itself")
	eq(party().paused_by, Party.NOBODY, "by itself")
	var left := game_match().time_left_s
	go(40)
	eq(game_match().time_left_s, left, "the clock stands")
	back(0)
	back(1)
	screen(Asks.What.GO_ON)
	check(not party().paused, "on again")
	check(page.host.party_host.shape.count_left_ms > 0, "with a count")
	to_match()
	shows(["shape"], ["game", "hand"], "and plays")


func test_the_big_screen_started_again_while_sides_are_picked() -> void:
	await to_shape_round(2)
	var sides := party().sides.duplicate()
	await restart_big()
	_board_again(1)
	eq(party().sides, sides, "the same sides")


func test_the_big_screen_started_again_in_the_match() -> void:
	await to_shape_match(2)
	fill(0, 2)
	go()
	await restart_big()
	_board_again(1)
	to_match()
	eq(game_match().boards[0].placed_count(), 0, "a new board")


func test_the_big_screen_started_again_at_the_results() -> void:
	await to_shape_match(2)
	match_to_results()
	var points := party().players.map(func(player: PlayerParty) -> int: return player.points)
	await restart_big()
	eq([party().phase, party().games_played], [Party.Phase.BOARD, 2], "the board after the Shape Race")
	eq(party().players.map(func(player: PlayerParty) -> int: return player.points), points, "points kept")
	shows(["board"], ["board"], "after the restart")


func test_pause_on_every_page_of_the_shape_race() -> void:
	await to_shape_round(2)
	_pause_and_go_on(["teams"], ["teams"], true)
	all_ready()
	_pause_and_go_on(["card"], ["card"], true)
	pictures_to(Party.Phase.GAME)
	go()
	_pause_and_go_on(["shape"], ["game", "hand"], true)
	to_match()
	_pause_and_go_on(["shape"], ["game", "hand"], true)
	to_match()
	fill(0, game_match().boards[0].lies.size())
	go(5)
	_pause_and_go_on(["shape"], ["game", "hand"], true)
	page.go_back()
	go()
	var ending := page.host.party_host.shape.ending_left_ms
	go(30)
	eq(page.host.party_host.shape.ending_left_ms, ending, "Pause holds the ending")
	check(ending > 0, "the ending was not over yet")
	page.pause.keep.pressed.emit()
	go()
	pictures_to(Party.Phase.RESULTS)
	go()
	_pause_and_go_on(["shape", "results"], ["results"], false)


func test_skip_game_while_sides_are_picked() -> void:
	await to_shape_round(2)
	_skip()


func test_skip_game_on_the_card() -> void:
	await to_shape_round(2)
	all_ready()
	_skip()


func test_skip_game_in_the_match_by_the_leaders_phone() -> void:
	await to_shape_match(2)
	tap(0, "pause")
	phones[0].pages.pause.skip.pressed.emit()
	go()
	_skipped()


## Decided, so it is not passed over (test_party_shape_skip.gd has what it gives).
func test_skip_game_in_the_ending_leads_to_the_results() -> void:
	await to_shape_match(2)
	fill(0, game_match().boards[0].lies.size())
	go(5)
	page.go_back()
	go()
	page.pause.skip.pressed.emit()
	go()
	eq([party().phase, party().games_played, party().paused], [Party.Phase.RESULTS, 2, false], "counted")
	shows(["shape", "results"], ["results"], "after Skip game")


func shows_on(ats: Array[int], small: Array[String]) -> void:
	for at in ats:
		eq(phone_up(at), small, "phone %d" % at)


func _board_again(played: int) -> void:
	eq([party().phase, party().games_played], [Party.Phase.BOARD, played], "the board before the Shape Race")
	shows(["board"], ["board"], "after the restart")
	go(FRESH_PICTURES)
	screen(Asks.What.NEXT)
	eq(party().phase, Party.Phase.TEAMS, "sides again")
	shows(["teams"], ["teams"], "and the page")
	all_ready()


func _pause_and_go_on(big: Array[String], small: Array[String], skippable: bool) -> void:
	page.go_back()
	go()
	check(party().paused, "%s: paused" % [big])
	eq(page.pause.skip.visible, skippable, "%s: Skip game on the big screen" % [big])
	eq(phone_up(0), ["pause"] as Array[String], "%s: the phone shows Pause" % [big])
	eq(phones[0].pages.pause.skip.visible, skippable, "%s: Skip game on the leader's phone" % [big])
	page.pause.keep.pressed.emit()
	go()
	check(not party().paused, "%s: on again" % [big])
	shows(big, small, "after Go on")


func _skip() -> void:
	page.go_back()
	go()
	page.pause.skip.pressed.emit()
	go()
	_skipped()


func _skipped() -> void:
	eq([party().phase, party().games_played, party().paused], [Party.Phase.BOARD, 2, false], "passed over")
	check(party().gains.is_empty(), "nothing given")
	eq(page.host.party_host.shape.under_way(), false, "the game is stopped")
	shows(["board"], ["board"], "after Skip game")
