## The phone's own floor falls with the big screen's after a results page of 4 s, as at a real party: from its start and
## in its group of stars (0.6 s of roof, then 1 s for each lower star count that somebody has), against a real host and
## real phones. Stars by hand: Rally places give 3, 2, 1; a shape nobody finished gives everybody 1.
extends "res://tests/party_phone_case.gd"

const PhoneLot := preload("res://scripts/party/screens/phone_lot.gd")
const Fall := preload("res://scripts/party/screens/phone_fall.gd")

## How long the results page is read before the leader goes on.
const RESULTS_S := 4.0
## The phone's pictures run this much faster while it is read, so that a test does not wait it out.
const HURRY := 10.0
## For adding up the pictures' times.
const SLACK_S := 0.001
const PICTURES := 400

## The time of the phone's pictures since it has the fall, and the longest of them.
var _pictures_s := 0.0
var _longest_s := 0.0


func _lot() -> PhoneLot:
	return _phone().pages.lot


func _shown(path: String) -> bool:
	var node := _lot().view.get_node_or_null("Built/Lot0/" + path) as Node3D
	return node != null and node.visible


## A game whose `places` are player numbers, this phone being player 1 and the others 2, 3; then the results page for
## 4 s of the phone's own pictures, and on to the reward.
func _to_reward_after_results(places: Array[int], others: int, games := 5, finished := true) -> void:
	await _in_lobby(SCREENS[0], games, true)
	if others > 1:
		join_phone("Kim")
		await _heard()
	hosting.ask(Asks.What.START, hosting.party.turn)
	past_goal(hosting.party)
	await _heard()
	settle(CARD_PICTURES)
	await _heard()
	hosting.party.reward_length_ms = 600000
	var result := Result.new()
	result.places = places
	result.kind = Result.Game.RALLY if finished else Result.Game.SHAPE_RACE
	result.finished = finished
	result.puzzle = "" if finished else "house"
	var kinds: Array[int] = [result.kind]
	hosting.party.kinds = kinds
	check(hosting.party.game_done(result), "the game is done")
	await _heard()
	settle()
	await _frames()
	Engine.time_scale = HURRY
	await tree.create_timer(RESULTS_S).timeout
	Engine.time_scale = 1.0
	_pictures_s = 0.0
	_longest_s = 0.0
	tree.process_frame.connect(_count_picture)
	hosting.ask(Asks.What.NEXT, hosting.party.turn)
	await _heard()
	eq(hosting.party.phase, Party.Phase.REWARD, "reward")


func _count_picture() -> void:
	if _lot()._fall == null:
		return
	var took := tree.root.get_process_delta_time()
	_pictures_s += took
	_longest_s = maxf(_longest_s, took)


## The fall has just begun, `group` turns after the roof; its floor comes at that time and not before.
func _falls_from_its_start(group: int) -> void:
	for i in PICTURES:
		# With one picture alone the comparison below would pass whatever the fall's clock does.
		if _lot().is_standing() and _pictures_s > _longest_s:
			break
		await tree.process_frame
	tree.process_frame.disconnect(_count_picture)
	_lot().set_process(false)
	var fall: Fall = _lot()._fall
	check(fall != null and _lot().dropping(), "the fall plays")
	if fall == null:
		return
	check(_pictures_s > _longest_s, "more than one of its pictures was counted: %s s, %s s" % [_pictures_s, _longest_s])
	# How long the house takes to build is this PC's, but the fall's time is that of its own pictures, no more and no
	# less, built or not: so it keeps up with the big screen. The picture it came in may be counted on one side only.
	check(absf(fall.time_s - _pictures_s) <= _longest_s + SLACK_S, "from its start: %s s in, %s s of its pictures" % [
		fall.time_s, _pictures_s])
	check(absf(fall.start_s() - (0.6 + group)) < 0.001, "group %d: starts at %s" % [group, fall.start_s()])
	fall.time_s = 0.0
	_lot().advance(0.6 + group - 0.05)
	check(not _shown("House/Newest"), "no floor before %s s" % (0.6 + group))
	_lot().advance(0.1)
	check(_shown("House/Newest") or _shown("House/Under"), "the floor comes")


func test_the_winner_of_two_falls_after_the_loser() -> void:
	# 3 stars beside 2: group 1.
	await _to_reward_after_results([1, 2] as Array[int], 1)
	await _falls_from_its_start(1)


func test_the_loser_of_two_falls_first() -> void:
	await _to_reward_after_results([2, 1] as Array[int], 1)
	await _falls_from_its_start(0)


func test_first_of_three_falls_after_both_others() -> void:
	# 3 stars beside 2 and 1: group 2.
	await _to_reward_after_results([1, 2, 3] as Array[int], 2)
	await _falls_from_its_start(2)


func test_third_of_three_falls_first() -> void:
	await _to_reward_after_results([2, 3, 1] as Array[int], 2)
	await _falls_from_its_start(0)


func test_the_last_games_two_floors_start_with_the_big_screen() -> void:
	await _to_reward_after_results([1, 2] as Array[int], 1, 1)
	await _falls_from_its_start(1)
	check(_lot().shown_lot().entries[-1].double, "two floors")


func test_a_game_nobody_won_falls_at_once() -> void:
	# Everybody gets 1 star: group 0.
	await _to_reward_after_results([1, 2] as Array[int], 1, 5, false)
	await _falls_from_its_start(0)
