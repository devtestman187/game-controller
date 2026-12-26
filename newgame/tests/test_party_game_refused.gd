## A game that cannot be played does not hold the party up: it is tried once and passed over.
extends "res://tests/party_host_case.gd"

const Games := preload("res://scripts/party/party_games.gd")
const Game := preload("res://scripts/party/party_game.gd")


class Refusing:
	extends Game
	var tries := 0

	func start(_players: Array[Player], _game_seed: int) -> bool:
		tries += 1
		return false


func test_a_game_that_does_not_start_is_tried_once_and_passed_over() -> void:
	start()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var games := Games.new(server, rng)
	var refusing := Refusing.new()
	games._games[Result.Game.RALLY] = refusing
	var offered: Array[int] = [Result.Game.RALLY]
	var party := Party.new(offered, rng)
	party.join(1, 1)
	party.phase = Party.Phase.GAME
	for picture in 5:
		games.follow(party)
	eq(refusing.tries, 1, "tries")
	eq([party.phase, party.games_played], [Party.Phase.BOARD, 1], "on the board, the game counted")
