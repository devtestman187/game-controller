## The host's app restarts over the real link, during a game and between games: the phones find it again and every
## player has the same number, seat, color, name and points; a new player of the next lobby gets a new number.
extends "res://tests/party_link_case.gd"

const Reward := preload("res://scripts/party/party_reward.gd")

## Longer than the 30 s a lobby keeps a gone player.
const LAPSE_PICTURES := 320
## Points for the places of a Rally (plan, "Points"); the last game of three counts double.
const TABLE: Array[int] = [3, 2, 1, 1]

## The port the next host listens on: a phone's secret is for one address and port. 0 takes any.
var _port := 0
## The color of each phone's car in the last race it heard of, by phone.
var _colors: Dictionary[JoinClient, int] = {}


func start() -> void:
	server = HostServer.new()
	eq(server.start(LOOPBACK, _port), OK, "host started")


## Ada and Ben, numbers and seats 1 and 2. A third came and lapsed, so number 3 is used up though nobody has it.
func _two_and_one_gone() -> void:
	open_party_of(["Ada", "Ben"])
	var gone := join_phone("Gil")
	settle()
	gone.close()
	settle(LAPSE_PICTURES)
	phones.erase(gone)
	gone.free()
	eq(hosting.party.players.size(), 2, "lapsed")
	for phone in phones:
		phone.race_received.connect(func(message: Message) -> void: _colors[phone] = message.color)
	check(hosting.party.set_length(3), "3 games")


## [number, seat, name, points] of every player.
func _roster() -> Array:
	return hosting.party.players.map(
		func(player: Variant) -> Array: return [player.number, player.seat, player.name, player.points])


func _all_here() -> bool:
	return hosting.party.players.all(func(player: Variant) -> bool: return player.here)


## The app ends without a word and starts again on the same port, going on with the saved party.
func _restart_host() -> void:
	_port = server.port()
	drop_host()
	mount_host()
	check(hosting.go_on_saved(), "goes on")
	for i in MOST_PICTURES:
		if _all_here():
			break
		picture()
		OS.delay_msec(1)
	check(_all_here(), "every phone found the host again")
	settle()


## What the roster and the phones say after the restart, against what they said before it.
func _same_as(roster: Array, seats: Array) -> void:
	eq(_roster(), roster, "number, seat, name and points")
	eq(phones.map(func(phone: JoinClient) -> int: return phone.seat()), seats, "the phones' seats")
	for i in phones.size():
		var news := phones[i].party()
		eq([news.phase, news.points], ["board", roster[i][3]], "phone %d told" % (i + 1))


func _new_player_gets_number(number: int) -> void:
	tap(phones[0], "end")
	tap(phones[0], "fresh")
	join_phone("Cleo")
	settle()
	eq(hosting.party.phase, Party.Phase.LOBBY, "lobby")
	eq(hosting.party.players.map(func(player: Variant) -> int: return player.number), [1, 2, number], "numbers")


func test_the_host_restarts_during_game_1() -> void:
	_two_and_one_gone()
	start_by_phones()
	check(pictures_to(Party.Phase.GAME), "game 1")
	settle()
	var roster := _roster()
	eq(roster, [[1, 1, "Ada", 0], [2, 2, "Ben", 0]], "before")
	var colors := _colors.duplicate()
	eq(colors.size(), 2, "both cars have a color")
	_colors.clear()
	_restart_host()
	_same_as(roster, [1, 2])
	eq(hosting.party.games_played, 0, "game 1 is still to be played")
	tap(phones[0], "next")
	check(pictures_to(Party.Phase.GAME), "game 1 again")
	settle()
	eq(_colors, colors, "the same colors")
	_new_player_gets_number(4)


func test_the_host_restarts_after_game_2() -> void:
	_two_and_one_gone()
	start_by_phones()
	for game in 2:
		check(pictures_to(Party.Phase.RESULTS), "game %d over" % (game + 1))
		settle()
		tap(phones[0], "next")
		if game == 0:
			tap(phones[0], "next")
	var roster := _roster()
	check(roster[0][3] > 0 and roster[1][3] > 0, "points to keep")
	var colors := _colors.duplicate()
	_colors.clear()
	_restart_host()
	_same_as(roster, [1, 2])
	eq(hosting.party.games_played, 2, "two games played")
	tap(phones[0], "next")
	check(pictures_to(Party.Phase.RESULTS), "game 3 over")
	settle()
	eq(_colors, colors, "the same colors")
	var order := places_by_number()
	for i in 2:
		eq(phones[i].party().points, roster[i][3] + TABLE[order.find(i + 1)] * 2, "phone %d adds double" % (i + 1))
	tap(phones[0], "next")
	_new_player_gets_number(4)


## "number text" for every reward anybody has.
func _rewards() -> Array[String]:
	var held: Array[String] = []
	for player in hosting.party.players:
		for reward: Reward in player.rewards:
			held.append("%d %s" % [player.number, reward.text()])
	return held


func test_the_host_restarts_during_the_reward() -> void:
	open_party_of(["Ada", "Ben"])
	# The app's own length is 0, which skips the reward.
	hosting.party.reward_length_ms = 8000
	start_by_phones()
	check(pictures_to(Party.Phase.RESULTS), "game 1 over")
	settle()
	tap(phones[0], "next")
	eq(hosting.party.phase, Party.Phase.REWARD, "on the reward")
	var won := _rewards()
	# A Rally gives one reward: to the first player in.
	eq(won.size(), 1, "one reward before")
	_restart_host()
	eq(_rewards(), won, "the same player has it, once")
