## The games a host runs, one for each kind the table gives a script, and which of them the party is at. What a phone
## does reaches all of them, and only the one of the party's kind is started.
extends RefCounted

const HostServer := preload("res://scripts/join/host_server.gd")
const Message := preload("res://scripts/join/message.gd")
const Party := preload("res://scripts/party/party.gd")
const Kinds := preload("res://scripts/party/party_kinds.gd")
const Game := preload("res://scripts/party/party_game.gd")
## For what the Rally's own pages read; the party's rules go by Game.
const RallyGame := preload("res://scripts/party/party_rally_game.gd")

var rally: RallyGame

## By kind; a kind a page plays has none.
var _games: Dictionary[int, Game] = {}
var _rng: RandomNumberGenerator


## `rng` is the chance of each game.
func _init(server: HostServer, rng: RandomNumberGenerator) -> void:
	_rng = rng
	for kind in Kinds.table:
		if kind.game != "":
			var game: Game = (load(kind.game) as GDScript).new()
			game.open(server)
			_games[kind.id] = game
	rally = _games[RallyGame.KIND]


func read_choices() -> void:
	for game: Game in _games.values():
		game.read_choices()


func step(delta_ms: int, exact_s: float) -> void:
	for game: Game in _games.values():
		game.step(delta_ms, exact_s)


func came(seat: int, number: int) -> void:
	for game: Game in _games.values():
		game.came(seat, number)


func gone(seat: int) -> void:
	for game: Game in _games.values():
		game.gone(seat)


func input(seat: int, message: Message) -> void:
	for game: Game in _games.values():
		game.input(seat, message)


## Starts the game of the party's kind in GAME, or passes over one that cannot be played; stops it after the results,
## and holds it while the party is paused.
func follow(party: Party) -> void:
	var playing := party.phase == Party.Phase.GAME
	if playing:
		var game := _current(party)
		if game != null and not game.under_way() and not game.start(party.players, _rng.randi()):
			party.skip()
			playing = false
	elif party.phase != Party.Phase.RESULTS:
		for game: Game in _games.values():
			if game.under_way():
				game.stop()
	for game: Game in _games.values():
		game.hold(party.paused, playing)


## After a request: tells the game when it was one that went on after a pause.
func go_on(party: Party, was_paused: bool) -> void:
	var game := _current(party)
	if was_paused and not party.paused and party.phase == Party.Phase.GAME and game != null:
		game.go_on()


## Gives the party a finished game's result; true when it took one. It takes one only in a game that is not paused, so
## it gets each game's once.
func give_result(party: Party) -> bool:
	var game := _current(party)
	if party.phase != Party.Phase.GAME or game == null or not game.under_way():
		return false
	var result := game.result(party.players)
	return game.is_over() and party.game_done(result)


# Null for a kind a page plays.
func _current(party: Party) -> Game:
	return _games.get(party.kind())
