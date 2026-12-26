## The own new floor comes into everybody's own house on their phone, timed as the big screen's moment is: the roof
## lifts 0.6 s, the floor of N stars starts at 0.6 + (N-1) s (every lower count being somebody's here) and travels in
## the first 0.7 of its 1 s. Against a real party host; the test steps the time itself. Heights are house_sizes' sums by hand: foundation 1.19, a part 0.656,
## a floor of N stars 2 + N parts. A first game's floor stands at 1.19; with 3 stars the roof rests at
## 1.19 + 5 * 0.656 = 4.47, with 2 stars at 1.19 + 4 * 0.656 = 3.814.
extends "res://tests/party_phone_case.gd"

const PhoneLot := preload("res://scripts/party/screens/phone_lot.gd")
const HousePaint := preload("res://scripts/house/house_paint.gd")

const LONG_MS := 600000
## Far more pictures than one lot's steps.
const PICTURES := 400
const NEAR := 0.01


func _lot() -> PhoneLot:
	return _phone().pages.lot


func _part(path: String) -> Node3D:
	return _lot().view.get_node_or_null("Built/Lot0/" + path) as Node3D


func _sign() -> Label:
	return _lot().get_node_or_null("PlusSign") as Label


func _signed() -> String:
	var plus := _sign()
	return plus.text if plus != null and plus.visible else ""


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


## A first game won by player `winner`; this phone is player 1 when it leads, else 2. A third player comes last, so that
## somebody has 1, 2 and 3 stars and each count has its turn. The fall's time is left to the test from here on, and the
## lot stands.
func _to_reward(winner: int, leads := true, kind := Result.Game.RALLY, games := 5) -> void:
	await _in_lobby(SCREENS[0], games, leads)
	join_phone("Kim")
	await _heard()
	hosting.ask(Asks.What.START, hosting.party.turn)
	past_goal(hosting.party)
	await _heard()
	settle(CARD_PICTURES)
	await _heard()
	hosting.party.reward_length_ms = LONG_MS
	await _finish([winner, 3 - winner, 3] as Array[int], kind)
	await _next()
	eq(hosting.party.phase, Party.Phase.REWARD, "reward")
	_lot().set_process(false)
	await _until_standing()


func _at(path: String, want: Vector3, what: String) -> void:
	var node := _part(path)
	var got := Vector3.INF if node == null else node.position
	check(got.distance_to(want) < NEAR, "%s: %s is at %s, not %s" % [what, path, got, want])


func _shown(path: String) -> bool:
	var node := _part(path)
	return node != null and node.visible


func _high(path: String) -> float:
	var node := _part(path)
	return -100.0 if node == null else node.position.y


func test_the_winners_floor_comes_in_under_the_lifted_roof_and_the_toy_hops() -> void:
	await _to_reward(1)
	check(_lot().dropping(), "the fall plays")
	check(not _shown("House/Newest"), "no floor before its time")
	# Under 0.1 s in: the roof has barely left the old floors (at 1.19).
	check(_high("House/Roof") < 1.6, "roof low: %s" % _high("House/Roof"))
	# The roof lifts in the 0.6 s before the floor of 3 stars comes, so from 2.0 to 2.6 s.
	_lot().advance(1.9)
	_at("House/Roof", Vector3(0, 1.19, 0), "still on the old floors at 1.9 s")
	_lot().advance(0.5)
	check(not _shown("House/Newest"), "3 stars start at 2.6 s, not at 2.4")
	check(_high("House/Roof") > 2.0 and _high("House/Roof") < 4.4, "lifting at 2.4 s: %s" % _high("House/Roof"))
	_lot().advance(0.3)
	check(_shown("House/Newest"), "in the air at 2.7 s")
	_at("House/Roof", Vector3(0, 4.47, 0), "lifted by 2.6 s")
	var at := Vector3.ZERO if _part("House/Newest") == null else _part("House/Newest").position
	check(at.y > 1.6 and at.z > 0.5, "from above and from toward the camera: %s" % at)
	eq(_signed(), "", "no sign before 3.0 s")
	_lot().advance(1.0)
	_at("House/Newest", Vector3(0, 1.19, 0), "landed at 3.3 s")
	eq(_signed(), "+3", "the sign")
	var jumping := _high("Toy")
	_lot().advance(2.0)
	check(not _lot().dropping(), "over")
	check(jumping > _high("Toy") + 0.2, "it hopped: %s over %s" % [jumping, _high("Toy")])
	_at("House/Roof", Vector3(0, 4.47, 0), "the roof stays")
	eq(_signed(), "+3", "the sign stays while the reward does")


func test_a_player_who_did_not_win_gets_their_own_floor_too_and_sooner() -> void:
	await _to_reward(1, false)
	_lot().advance(1.4)
	check(not _shown("House/Newest"), "2 stars start at 1.6 s")
	_lot().advance(0.3)
	check(_shown("House/Newest"), "in the air at 1.7 s")
	_lot().advance(1.5)
	_at("House/Newest", Vector3(0, 1.19, 0), "landed")
	_at("House/Roof", Vector3(0, 3.814, 0), "the roof on it")
	eq(_signed(), "+2", "its stars")


func test_the_sign_is_large_gold_with_a_dark_edge_and_beside_the_house() -> void:
	await _to_reward(1)
	_lot().advance(4.0)
	var plus := _sign()
	check(plus != null and plus.visible, "a sign")
	if plus == null:
		return
	# 440 px high: at least an eighth of it, so that a 6-year-old reads it at once.
	check(plus.get_theme_font_size("font_size") >= 55, "size %s" % plus.get_theme_font_size("font_size"))
	check(plus.get_theme_constant("outline_size") >= 8, "an edge")
	var ink := plus.get_theme_color("font_color")
	check(ink.r > 0.9 and ink.g > 0.7 and ink.b < 0.5, "gold: %s" % ink)
	check(plus.get_theme_color("font_outline_color").get_luminance() < 0.2, "a dark edge")
	var box := plus.get_rect()
	check(Rect2(Vector2.ZERO, _lot().size).encloses(box), "on the screen %s: %s" % [_lot().size, box])
	var go_on := _seen("GoOn").get_global_rect()
	check(not plus.get_global_rect().intersects(go_on), "clear of Go on %s: %s" % [go_on, plus.get_global_rect()])
	var camera := _lot().view.camera
	# The house is 4.55 wide and 3.0 deep; the new floor's middle is at 1.19 + 5 * 0.656 / 2 = 2.83.
	var right := camera.unproject_position(Vector3(2.275, 2.83, 1.5)).x
	var left := camera.unproject_position(Vector3(-2.275, 2.83, 1.5)).x
	check(box.position.x >= right or box.end.x <= left, "beside the floor %s..%s: %s" % [left, right, box])


## The "+" beside a double entry's lower floor.
func _under_sign() -> Label:
	return _lot().get_node_or_null("PlusSignUnder") as Label


# The only game of a party is its last one: it counts twice, two golden floors of 3 stars.
func test_the_last_game_puts_a_plus_beside_each_golden_floor() -> void:
	await _to_reward(1, true, Result.Game.RALLY, 1)
	check(_lot().shown_lot().entries[-1].double, "a double entry")
	_lot().advance(6.0)
	var upper := _sign()
	var lower := _under_sign()
	check(upper != null and upper.visible and lower != null and lower.visible, "two signs")
	if upper == null or lower == null:
		return
	eq(upper.text, "+3", "the upper")
	eq(lower.text, "+3", "the lower")
	var camera := _lot().view.camera
	# Two floors of 5 parts on the foundation at 1.19: their middles are 2.5 and 7.5 parts of 0.656 above it.
	var low := camera.unproject_position(Vector3(0, 2.83, 1.5)).y
	var high := camera.unproject_position(Vector3(0, 6.11, 1.5)).y
	for pair: Array in [[lower, low], [upper, high]]:
		var plus: Label = pair[0]
		var middle: float = pair[1]
		var box := plus.get_rect()
		check(box.position.y < middle and box.end.y > middle, "beside its floor at %s: %s" % [middle, box])
		check(Rect2(Vector2.ZERO, _lot().size).encloses(box), "on the screen: %s" % box)
		check(not plus.get_global_rect().intersects(_seen("GoOn").get_global_rect()), "clear of Go on")
	check(not upper.get_rect().intersects(lower.get_rect()), "apart: %s %s" % [upper.get_rect(), lower.get_rect()])
	_lot().end_fall()
	check(not upper.visible and not lower.visible, "both go")


func test_a_single_floor_has_one_plus() -> void:
	await _to_reward(1)
	_lot().advance(6.0)
	check(_under_sign() == null or not _under_sign().visible, "no second sign")


func test_a_still_lot_after_the_fall_draws_nothing_new() -> void:
	await _to_reward(1)
	_lot().advance(6.0)
	check(not _lot().dropping(), "over")
	check(not HousePaint.is_still(), "the prizes move again")
	HousePaint.hold(&"test")
	_lot().advance(1.0)
	var drawn := _lot().draws
	var toy := _part("Toy").transform
	_lot().advance(1.0)
	for i in 10:
		await tree.process_frame
	eq(_lot().draws, drawn, "no new drawing")
	eq(_part("Toy").transform, toy, "the toy is still")
	HousePaint.release(&"test")


func test_the_prizes_are_held_while_it_falls_and_let_go_when_put_away() -> void:
	await _to_reward(1)
	check(HousePaint.is_still(), "held while it falls")
	_lot().set_shown(false)
	HousePaint.hold(&"other")
	HousePaint.release(&"other")
	check(not HousePaint.is_still(), "let go when put away")
	_lot().set_shown(true)
	check(HousePaint.is_still(), "held again")
	_lot().advance(6.0)
	check(not HousePaint.is_still(), "let go when over")


func test_a_paused_fall_stands_still_and_goes_on_after() -> void:
	await _to_reward(1)
	_lot().advance(2.8)
	var falling := _high("House/Newest")
	hosting.ask(Asks.What.PAUSE, hosting.party.turn)
	await _heard()
	check(hosting.party.paused, "paused")
	_lot().set_process(false)
	_lot().advance(3.0)
	eq(_high("House/Newest"), falling, "still while paused")
	hosting.ask(Asks.What.GO_ON, hosting.party.turn)
	await _heard()
	_lot().set_process(false)
	await _until_standing()
	check(_lot().dropping(), "goes on")
	_lot().advance(0.1)
	var now := _high("House/Newest")
	check(now < falling, "from where it was: %s under %s" % [now, falling])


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
	check(not _lot().dropping(), "no fall")
	check(_shown("House/Newest"), "the floor stands")
	_at("House/Newest", Vector3(0, 1.19, 0), "at its place")
	eq(_signed(), "", "no sign")


func test_go_on_ends_the_fall_with_the_house_standing() -> void:
	await _to_reward(1)
	_lot().advance(2.8)
	# Past the reward's first 1.5 s, in which "Next" does nothing.
	settle(20)
	await _next()
	eq(hosting.party.phase, Party.Phase.BOARD, "board")
	await _until_standing()
	check(not _lot().dropping(), "ended")
	_at("House/Newest", Vector3(0, 1.19, 0), "the floor stands")
	_at("House/Roof", Vector3(0, 4.47, 0), "under the roof")
	eq(_signed(), "", "no sign on the board")
	check(not HousePaint.is_still(), "let go")


func test_the_second_of_two_winners_says_you_won_and_sees_the_fall() -> void:
	# Both finish the shape, and this phone is player 2.
	await _to_reward(1, false, Result.Game.SHAPE_RACE)
	check(_lot().dropping(), "the fall plays")
	_lot().advance(8.0)
	eq(_words("RewardWords"), "You won a statue!", "words")
