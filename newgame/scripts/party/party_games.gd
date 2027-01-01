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
## For what the Shape Race's page reads.
const ShapeGame := preload("res://scripts/party/party_shape_game.gd")

var rally: RallyGame
var shape: ShapeGame

## By kind; a kind a page plays has none.
var _games: Dictionary[int, Game] = {}
var _rng: RandomNumberGenerator
var _page_played: Array[int] = []


## `rng` is the chance of each game. `page_played` are the kinds this host leaves to a page, whether the table has a
## game for them or not.
func _init(server: HostServer, rng: RandomNumberGenerator, page_played: Array[int] = []) -> void:
	_rng = rng
	_page_played = page_played
	for kind in Kinds.table:
		if kind.game != "" and not page_played.has(kind.id):
			var game: Game = (load(kind.game) as GDScript).new()
			game.open(server)
			_games[kind.id] = game
	rally = _games[RallyGame.KIND]
	shape = _games.get(ShapeGame.KIND)


## The big screen, for the games that are laid out for its size.
func on_screen(view: Vector2, safe: Rect2, phone: bool) -> void:
	for game: Game in _games.values():
		game.on_screen(view, safe, phone)


## The host leaves: nothing is left running.
func close() -> void:
	for game: Game in _games.values():
		if game.under_way():
			game.stop()
		game.drop_ahead()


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
## and holds it while the party is paused. While sides are picked and on its card the game may get ready early.
func follow(party: Party) -> void:
	var playing := party.phase == Party.Phase.GAME
	var current := _current(party)
	_tell_sides(party, current)
	if playing:
		if not _goes(party, current):
			party.skip()
			playing = false
	elif party.phase != Party.Phase.RESULTS:
		for game: Game in _games.values():
			if game.under_way():
				game.stop()
	_follow_ahead(party)
	for game: Game in _games.values():
		game.hold(party.paused, playing)


# Whether the party's game runs, started here if it has to be. One without a game here is its page's; where no page
# plays it either, the party would wait for ever.
func _goes(party: Party, game: Game) -> bool:
	if game == null:
		return _page_played.has(party.kind())
	return game.under_way() or game.start(party.players, _rng.randi())


# Outside picking sides, the card and the game, what was made early is not wanted after all.
func _follow_ahead(party: Party) -> void:
	if party.phase == Party.Phase.GAME:
		return
	var current := _current(party)
	for game: Game in _games.values():
		if game == current and (party.phase == Party.Phase.TEAMS or party.phase == Party.Phase.CARD):
			game.ahead(party.players, _rng.randi)
		else:
			game.drop_ahead()


# Who stands where; empty for a game without teams.
func _tell_sides(party: Party, game: Game) -> void:
	if game != null:
		game.stand(party.sides, party.one_team)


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
	if not game.is_over():
		# A result that is not given yet counts if the party leaves the game before its ending is over.
		party.ending = result
		return false
	return party.game_done(result)


# Null for a kind a page plays.
func _current(party: Party) -> Game:
	return _games.get(party.kind())
