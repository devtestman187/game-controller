## The phone's own lot behind its party pages, and the reward page, against a real party host over loopback.
extends "res://tests/party_phone_case.gd"

const PhoneReward := preload("res://scripts/party/screens/phone_reward.gd")
const PhoneLot := preload("res://scripts/party/screens/phone_lot.gd")

## Longer than any test here lasts, so the reward waits for "Go on".
const LONG_MS := 600000
## 2 s of 100 ms pictures: past the reward's 1.5 s.
const PAST_REWARD_PICTURES := 20


func _lot() -> PhoneLot:
	return _phone().pages.lot


func _lot_shown() -> bool:
	return _lot().visible and _lot().picture.get_parent() == _lot()


## The running game ends with these places, first to last.
func _finish(places: Array[int], kind := Result.Game.RALLY) -> void:
	var result := Result.new()
	result.places = places
	result.kind = kind
	# A statue needs a shape that was finished.
	result.finished = true
	result.puzzle = "house" if kind == Result.Game.SHAPE_RACE else ""
	var kinds: Array[int] = [kind]
	hosting.party.kinds = kinds
	check(hosting.party.game_done(result), "the game is done")
	await _heard()


## A first game won by player `winner`; this phone is player 1 when it leads, else 2.
func _to_reward(winner: int, leads := true, kind := Result.Game.RALLY) -> void:
	await _to_game(SCREENS[0], 5, leads)
	hosting.party.reward_length_ms = LONG_MS
	await _finish([winner, 3 - winner] as Array[int], kind)
	hosting.ask(Asks.What.NEXT, hosting.party.turn)
	await _heard()
	eq(hosting.party.phase, Party.Phase.REWARD, "reward")


func test_the_lot_stands_behind_the_lobby_and_is_put_away_to_play() -> void:
	await _in_lobby()
	check(_lot_shown(), "lobby")
	hosting.ask(Asks.What.START, hosting.party.turn)
	past_goal(hosting.party)
	await _heard()
	check(not _lot_shown(), "card")
	settle(CARD_PICTURES)
	await _heard()
	check(not _lot_shown(), "game")
	await _finish([1, 2] as Array[int])
	check(not _lot_shown(), "results")
	eq(_lot().shown_lot().entries.size(), 0, "the new floor is not on the house yet")
	hosting.ask(Asks.What.NEXT, hosting.party.turn)
	await _heard()
	await _watch_moment()
	await _heard()
	eq(hosting.party.phase, Party.Phase.BOARD, "board")
	check(_lot_shown(), "board")
	eq(_lot().shown_lot().entries.size(), 1, "the game's floor")


func test_the_winners_phone_says_you_won_a_trophy() -> void:
	await _to_reward(1)
	# The words wait for the floor to land (test_party_phone_moment.gd): put the fall away.
	_lot().end_fall()
	eq(_words("RewardWords"), "You won a trophy!", "words")
	eq(_words("GoOn"), "Continue", "the leader's button")
	check(_seen("WinnerHead") == null, "no head beside the winner's own lot")
	check(_lot_shown(), "the lot")
	eq(_lot().shown_lot().entries.size(), 1, "the new floor")


func test_a_shape_race_gives_a_statue() -> void:
	await _to_reward(1, true, Result.Game.SHAPE_RACE)
	_lot().end_fall()
	eq(_words("RewardWords"), "You won a statue!", "words")


func test_the_other_phone_is_told_who_won_and_sees_their_toy() -> void:
	# This phone is player 2; Leo, who joined first, wins and leads.
	await _to_reward(1, false)
	eq(_words("RewardWords"), "Leo won a trophy!", "words")
	check(_seen("WinnerHead") != null, "the winner's head")
	check(_seen("GoOn") == null, "only the leader goes on")


func test_two_winners_that_are_not_you_get_no_words() -> void:
	var page := PhoneReward.new()
	var told := Message.new()
	told.phase = "reward"
	told.kind = "rally"
	page.show_told(told, null)
	check(not page.words.visible, "no words")
	check(not page.head.visible, "no head")
	page.free()


func test_go_on_waits_a_moment_and_then_goes_to_the_board() -> void:
	await _to_reward(1)
	_phone().pass_time(0.0)
	_phone().pass_time(1.0)
	check(_phone().swallows_back(), "a press after 1 s does nothing")
	_phone().pass_time(0.6)
	check(not _phone().swallows_back(), "a press after 1.6 s counts")
	settle(PAST_REWARD_PICTURES)
	await _heard()
	(_seen("GoOn") as Button).pressed.emit()
	await _heard()
	eq(hosting.party.phase, Party.Phase.BOARD, "board")


func test_the_champions_lot_wears_the_crown_at_the_end() -> void:
	await _to_game(SCREENS[0], 1, true)
	await _finish([1, 2] as Array[int])
	hosting.ask(Asks.What.NEXT, hosting.party.turn)
	await _heard()
	await _watch_moment()
	await _heard()
	eq(hosting.party.phase, Party.Phase.END, "end")
	check(_lot_shown(), "the lot")
	eq(_lot().shown_lot().champion, true, "champion")
	eq(_lot().shown_lot().leads, true, "crown")
