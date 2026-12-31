## One more kind is one more row: a made-up game with teams goes from its card to the towers through a whole party at
## the host, which has never heard of it. No phone here, as the messages to phones have no word for it.
extends "res://tests/party_host_case.gd"

const Kinds := preload("res://scripts/party/party_kinds.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const MadeUp := preload("res://tests/made_up_game.gd")

var _row: Kinds.Kind


func unmount() -> void:
	Kinds.table.erase(_row)
	MadeUp.starts.clear()
	super()


func test_a_made_up_kind_with_teams_goes_from_card_to_tower() -> void:
	_add_row()
	_open_for_two()
	eq(_party().kinds, [Result.Game.RALLY, MadeUp.KIND, Result.Game.RALLY] as Array[int], "the list")
	if not _play_and_move_on(Party.Phase.BOARD):
		return
	eq([_party().phase, _party().kind()], [Party.Phase.CARD, MadeUp.KIND], "its card")
	eq(MadeUp.starts.size(), 0, "not before its card is over")
	check(pictures_to(Party.Phase.GAME), "in the game")
	eq(MadeUp.starts, [[1, 2]], "started with the seats")
	check(hosting.race.session == null, "no race under it")
	check(pictures_to(Party.Phase.RESULTS), "its results")
	eq(_party().last_result.kind, MadeUp.KIND, "kind")
	# The winning side 3 stars, the other 1 (plan section 3).
	eq(_party().gains, {1: 3, 2: 1} as Dictionary[int, int], "stars")
	if not _move_on(Party.Phase.BOARD) or not _play_and_move_on(Party.Phase.END):
		return
	eq(_middle_floors(), ["balloon 3", "balloon 1"], "the middle floors")
	eq(_rewards(1).has("statue:balloon"), true, "the winner's statue: %s" % [_rewards(1)])
	eq(_rewards(2).has("statue:balloon"), false, "none for the other side: %s" % [_rewards(2)])


func test_a_pause_holds_a_made_up_game() -> void:
	_add_row()
	_open_for_two()
	_party().allowed = [MadeUp.KIND] as Array[int]
	_party().start()
	past_goal(_party())
	check(pictures_to(Party.Phase.GAME), "in the game")
	eq(MadeUp.starts, [[1, 2]], "the made-up game")
	check(screen(Asks.What.PAUSE), "paused")
	for i in 10:
		picture()
	eq(_party().phase, Party.Phase.GAME, "still in the game")
	check(screen(Asks.What.GO_ON), "goes on")
	# Two of its three pictures are still to play, as none counted in the pause.
	picture()
	eq(_party().phase, Party.Phase.GAME, "one picture on")
	check(pictures_to(Party.Phase.RESULTS), "ends")


func _add_row() -> void:
	_row = Kinds.Kind.new()
	_row.id = MadeUp.KIND
	_row.title = "Made up"
	_row.prize = "balloon"
	_row.teams = true
	_row.phones = true
	_row.game = "res://tests/made_up_game.gd"
	Kinds.table.append(_row)


## A party of 3 games with two players, on the card of the first.
func _open_for_two() -> void:
	remove_save()
	mount_host()
	hosting.open_party()
	_party().join(1, 1)
	_party().join(2, 2)
	hosting.set_length(3)
	start_to_card()


func _party() -> Party:
	return hosting.party


## From a card through the game, then on past its results and moment to the board or the end, and off the board.
func _play_and_move_on(to: Party.Phase) -> bool:
	if not pictures_to(Party.Phase.RESULTS):
		check(false, "game %d ends" % (_party().games_played + 1))
		return false
	return _move_on(to)


func _move_on(to: Party.Phase) -> bool:
	check(screen(Asks.What.NEXT), "Next at the results")
	check(pictures_to(to), "past the moment")
	if to == Party.Phase.BOARD:
		check(screen(Asks.What.NEXT), "Next at the board")
		past_goal(_party())
	return _party().phase != Party.Phase.RESULTS


## The second game's floor of both towers, prize and stars. Each tower has 3 floors that count 4: one a game, and the
## last game's golden one counts two.
func _middle_floors() -> Array:
	var out: Array = []
	for number: int in [1, 2]:
		var player := _party().player(number)
		var floors := Entry.floors(player.entries)
		eq([floors.size(), floors.reduce(func(sum: int, each: HouseFloor) -> int: return sum + each.counts(), 0)],
			[3, 4], "floors of %d, and what they count" % number)
		var entry := player.entries[1]
		out.append("%s %d" % [entry.puzzle, entry.stars])
	return out


func _rewards(number: int) -> Array:
	return _party().player(number).rewards.map(func(reward: Reward) -> String: return reward.text())
