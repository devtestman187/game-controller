## Rewards in a party: given with the points, saved, and emptied by a new start.
extends "res://tests/party_case.gd"

const Save := preload("res://scripts/party/party_save.gd")
const Reward := preload("res://scripts/party/party_reward.gd")


## Each player's rewards as texts, in the players' order.
func _rewards(party: Party) -> Array:
	return party.players.map(func(player: Player) -> Array:
		return player.rewards.map(func(reward: Reward) -> String: return reward.text()))


func _reread(data: Dictionary) -> Party:
	var read: Variant = JSON.parse_string(JSON.stringify(data))
	return Save.from_data(read, RandomNumberGenerator.new())


func test_the_reward_is_given_with_the_points_before_the_save() -> void:
	var party := _at_game(2)
	var saved: Array = []
	party.save_due.connect(func() -> void: saved.append(Save.to_data(party)))
	_finish(party)
	eq(saved.size(), 1, "one save")
	var first: Dictionary = saved[0]["players"][0]
	eq([first["points"], first.get("rewards")], [3, ["cup"]], "both in it")


func test_the_last_game_doubles_the_points_and_not_the_rewards() -> void:
	var party := _at_end(2)
	# 3 + 3 + 3 doubled: 3 + 3 + 6 = 12; three games, three cups.
	eq(party.player(1).points, 12, "points")
	eq(_rewards(party), [["cup", "cup", "cup"], []], "one a game")


func test_a_skipped_game_leaves_the_rewards_as_they_were() -> void:
	var party := _at_card(2)
	_play(party)
	_ask(party, Party.SCREEN, Asks.What.NEXT)
	party.step(MOMENT_MS)
	_ask(party, Party.SCREEN, Asks.What.NEXT)
	party.skip()
	eq(_rewards(party), [["cup"], []], "still one")


func test_asking_twice_gives_the_reward_once() -> void:
	var party := _at_game(2)
	_finish(party)
	eq(_finish(party), false, "the second is refused")
	eq(_rewards(party), [["cup"], []], "once")


func test_a_restart_right_after_a_win_finds_the_reward_once() -> void:
	var party := _at_game(2)
	var saved: Array = []
	party.save_due.connect(func() -> void: saved.append(Save.to_data(party)))
	_finish(party)
	var back := _reread(saved[0])
	check(back != null, "the save is believed")
	if back == null:
		return
	eq(_rewards(back), [["cup"], []], "there")
	eq(_finish(back), false, "the game is not taken again")
	eq(_rewards(back), [["cup"], []], "once")


func test_a_statue_comes_back_with_its_puzzle() -> void:
	var party := _at_card(1)
	party.player(1).rewards.append(Reward.new("statue", "house"))
	party.games_played = 1
	var back := _reread(Save.to_data(party))
	check(back != null, "the save is believed")
	if back != null:
		eq(_rewards(back), [["statue:house"]], "the statue")


func test_play_again_empties_the_rewards_and_keeps_the_look() -> void:
	var party := _at_end(2)
	party.player(1).look.color = 5
	party.player(1).look.hat = "tuft"
	eq(_rewards(party), [["cup", "cup", "cup"], []], "won before")
	_ask(party, 1, Asks.What.AGAIN)
	eq(party.phase, Party.Phase.CARD, "playing again")
	eq(_rewards(party), [[], []], "emptied")
	eq([party.player(1).look.color, party.player(1).look.hat], [5, "tuft"], "look")


func test_new_party_empties_the_rewards() -> void:
	var party := _at_end(2)
	eq(_rewards(party), [["cup", "cup", "cup"], []], "won before")
	_ask(party, Party.SCREEN, Asks.What.FRESH)
	eq(party.phase, Party.Phase.LOBBY, "a new party")
	eq(_rewards(party), [[], []], "emptied")


## One believed save, one player with one game played, then each list in place of the rewards.
func _with_rewards(rewards: Variant) -> Party:
	var party := _at_card(1)
	party.games_played = 1
	var data := Save.to_data(party)
	data["players"][0]["rewards"] = rewards
	return _reread(data)


func test_a_save_with_a_known_reward_or_none_is_believed() -> void:
	for rewards: Array in [[], ["cup"], ["car"], ["statue:house"]]:
		check(_with_rewards(rewards) != null, "%s is believed" % [rewards])


func test_a_save_with_a_damaged_reward_is_refused() -> void:
	for rewards: Variant in [null, "cup", ["gold"], [1], ["statue"], ["statue:"], ["statue:A b"], ["cup:house"]]:
		check(_with_rewards(rewards) == null, "%s is refused" % [var_to_str(rewards)])


func test_a_save_with_more_rewards_than_games_played_is_refused() -> void:
	check(_with_rewards(["cup", "cup"]) == null, "two rewards, one game")
