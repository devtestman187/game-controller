## The reward drops on the winner's own phone: the town's own drop and cheer, timed as the big screen's moment is.
## Against a real party host. The test steps the drop's time itself.
extends "res://tests/party_phone_case.gd"

const PhoneLot := preload("res://scripts/party/screens/phone_lot.gd")

const LONG_MS := 600000
## Far more pictures than one lot's steps.
const PICTURES := 400


func _lot() -> PhoneLot:
	return _phone().pages.lot


func _part(path: String) -> Node3D:
	return _lot().view.get_node_or_null("Built/Lot0/" + path) as Node3D


func _until_standing() -> void:
	for i in PICTURES:
		if _lot().is_standing():
			return
		await tree.process_frame
	check(false, "the lot stands")


func _finish(places: Array[int], kind := Result.Game.RALLY) -> void:
	var result := Result.new()
	result.places = places
	result.kind = kind
	result.finished = true
	result.puzzle = "house" if kind == Result.Game.SHAPE_RACE else ""
	var kinds: Array[int] = [kind]
	hosting.party.kinds = kinds
	check(hosting.party.game_done(result), "the game is done")
	await _heard()


func _next() -> void:
	hosting.ask(Asks.What.NEXT, hosting.party.turn)
	await _heard()


## A first game won by player `winner`; this phone is player 1 when it leads, else 2. The drop's time is left to the
## test from here on, and the lot stands.
func _to_reward(winner: int, leads := true, kind := Result.Game.RALLY) -> void:
	await _to_game(SCREENS[0], 5, leads)
	hosting.party.reward_length_ms = LONG_MS
	await _finish([winner, 3 - winner] as Array[int], kind)
	await _next()
	eq(hosting.party.phase, Party.Phase.REWARD, "reward")
	_lot().set_process(false)
	await _until_standing()


func _height(path: String) -> float:
	var node := _part(path)
	return -100.0 if node == null else node.position.y


## The moment's times: the camera's 1.4 s and the shift's 0.8 s, a drop of 1 s from 2.2 s, a cheer of 2.6 s from
## 3.2 s whose first jump tops at 3.525 s.
func test_the_reward_drops_and_the_toy_cheers_on_the_winners_phone() -> void:
	await _to_reward(1)
	check(_lot().dropping(), "the drop plays")
	_lot().advance(1.0)
	check(_part("Reward0") != null and not _part("Reward0").visible, "not there before the drop")
	check(_part("Stand") != null, "the empty stand of a first win")
	_lot().advance(1.5)
	check(_part("Reward0").visible, "falling at 2.5 s")
	var falling := _height("Reward0")
	_lot().advance(1.0)
	var jumping := _height("Toy")
	_lot().advance(2.5)
	check(not _lot().dropping(), "over at 6 s")
	check(falling > _height("Reward0") + 0.5, "it fell: %s to %s" % [falling, _height("Reward0")])
	check(jumping > _height("Toy") + 0.2, "it jumped: %s over %s" % [jumping, _height("Toy")])
	check(_part("Reward0").visible, "the reward stands")
	check(_part("Stand") == null, "no stand left")


func test_a_still_lot_after_the_drop_draws_nothing_new() -> void:
	await _to_reward(1)
	var before := _lot().draws
	_lot().set_process(true)
	_lot().advance(6.0)
	var drawn := _lot().draws
	eq(drawn, before + 1, "one last drawing")
	check(not _lot().is_processing(), "nothing steps")
	check(_lot().picture.render_target_update_mode != SubViewport.UPDATE_ALWAYS, "not drawn each picture")
	var toy := _part("Toy").transform
	for i in 10:
		await tree.process_frame
	eq(_lot().draws, drawn, "no new drawing")
	eq(_part("Toy").transform, toy, "the toy is still")


func test_a_paused_drop_stands_still_and_goes_on_after() -> void:
	await _to_reward(1)
	_lot().advance(2.5)
	var falling := _height("Reward0")
	hosting.ask(Asks.What.PAUSE, hosting.party.turn)
	await _heard()
	check(hosting.party.paused, "paused")
	_lot().set_process(false)
	_lot().advance(3.0)
	eq(_height("Reward0"), falling, "still while paused")
	hosting.ask(Asks.What.GO_ON, hosting.party.turn)
	await _heard()
	_lot().set_process(false)
	await _until_standing()
	check(_lot().dropping(), "goes on")
	_lot().advance(0.1)
	check(_height("Reward0") < falling, "from where it was: %s under %s" % [_height("Reward0"), falling])


func test_a_phone_that_comes_back_in_the_middle_sees_it_standing() -> void:
	await _to_game(SCREENS[0], 5, true)
	hosting.party.reward_length_ms = LONG_MS
	await _finish([1, 2] as Array[int])
	var client := _phone().player.client
	client.pause()
	client.resume()
	await _next()
	check(until(func() -> bool:
		return client.party() != null and client.party().phase == "reward"), "back in the reward")
	await _frames()
	await _until_standing()
	check(not _lot().dropping(), "no drop")
	check(_part("Reward0") != null and _part("Reward0").visible, "the reward stands")


func test_go_on_ends_the_drop_with_the_reward_standing() -> void:
	await _to_reward(1)
	_lot().advance(2.5)
	# Past the reward's first 1.5 s, in which "Next" does nothing.
	settle(20)
	await _next()
	eq(hosting.party.phase, Party.Phase.BOARD, "board")
	await _until_standing()
	check(not _lot().dropping(), "ended")
	check(_part("Reward0") != null and _part("Reward0").visible, "the reward stands")
	check(_part("Stand") == null, "no stand left")


func test_the_second_of_two_winners_says_you_won_and_gets_the_drop() -> void:
	# Both finish the shape, and this phone is player 2.
	await _to_reward(1, false, Result.Game.SHAPE_RACE)
	eq(_words("RewardWords"), "You won a statue!", "words")
	check(_lot().dropping(), "the drop plays")


func test_a_phone_that_did_not_win_has_no_drop() -> void:
	await _to_reward(1, false)
	check(not _lot().dropping(), "no drop")
	eq(_lot().shown_lot().cheers, false, "no cheer")
