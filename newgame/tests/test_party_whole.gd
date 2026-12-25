## Whole parties by numbers, by the plan's "Batches" A4: 500 seeded parties of 1 to 8 players. They are played once
## and every test reads the same report; a failure names the seed, which plays the same party again.
extends "res://tests/case.gd"

const Driver := preload("res://tests/party_driver.gd")

const PARTIES := 500

static var _report: Driver.Report


func _played() -> Driver.Report:
	if _report == null:
		_report = Driver.Report.new()
		for party_seed in range(1, PARTIES + 1):
			Driver.new(party_seed, _report).run()
	return _report


func _holds(rule: String) -> void:
	var report := _played()
	check(not report.broken.has(rule), "%s: %s" % [rule, report.broken.get(rule, "")])


func _at_least(what: String, floor_count: int) -> void:
	var got: int = _played().counts.get(what, 0)
	check(got >= floor_count, "%s: got %d, want at least %d" % [what, got, floor_count])


func test_the_phase_is_valid_and_only_a_party_under_way_is_paused() -> void:
	_holds("phase")


func test_the_turn_never_goes_down_and_goes_up_with_phase_and_pause() -> void:
	_holds("turn")


func test_a_refused_or_old_request_changes_nothing() -> void:
	_holds("unchanged")


func test_nothing_is_taken_from_somebody_who_is_not_here() -> void:
	_holds("actor")


func test_points_are_only_what_the_tables_give() -> void:
	_holds("points")


func test_games_played_stay_within_the_length() -> void:
	_holds("games")


func test_numbers_and_seats_are_single_and_numbers_never_come_again() -> void:
	_holds("numbers")


func test_the_champions_are_exactly_those_on_the_most_points() -> void:
	_holds("champions")


func test_a_save_is_due_at_start_and_after_each_game_or_skip_only() -> void:
	_holds("save")


func test_a_restored_party_is_the_saved_one() -> void:
	_holds("restore")


func test_with_nobody_here_nothing_advances() -> void:
	_holds("nobody")


func test_there_is_always_a_way_on() -> void:
	_holds("stuck")


func test_with_one_player_here_only_their_presses_get_the_party_to_its_end() -> void:
	_holds("alone")


func test_rewards_are_only_what_the_rule_gives_and_none_is_lost_or_double() -> void:
	_holds("rewards")


func test_the_reward_is_shown_after_exactly_the_games_that_gave_one() -> void:
	_holds("reward_phase")


func test_the_parties_won_rewards_and_saw_them() -> void:
	# Measured on 500 parties: cups 1654, cars 189, statues 873, rewards shown 2143, "Next" in one 1335, restarts in one
	# 352. Floors about half of those.
	_at_least("cup", 800)
	_at_least("car", 90)
	_at_least("statue", 400)
	_at_least("reward_shown", 1000)
	_at_least("reward_next", 600)
	_at_least("reward_restores", 170)


func test_the_parties_had_drops_returns_joins_and_moments_with_nobody_here() -> void:
	# Measured on 500 parties: drops 4939, returns 5896, joins 1962, nobody moments 20095. Floors about half of those.
	_at_least("drops", 2400)
	_at_least("returns", 2900)
	_at_least("joins", 950)
	_at_least("nobody_moments", 10000)


func test_the_parties_really_got_somewhere() -> void:
	_at_least("reached_end", 350)
	_at_least("games", 2000)
	_at_least("skips", 300)
	_at_least("restores", 500)
	_at_least("json_restores", 200)
	_at_least("away_results", 500)
	_at_least("again", 100)
	_at_least("fresh", 50)
