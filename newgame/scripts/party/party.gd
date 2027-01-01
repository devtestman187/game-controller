## The party: its phases, turn number, pause, players and points. No scene, clock or socket: time comes in through
## step, chance through the generator given at the start.
## Nothing here checks who asks: a request from a person goes through party_asks.gd.
## Every value a save needs is a plain field, so a saved party is built by setting them.
extends RefCounted

const Player := preload("res://scripts/party/party_player.gd")
const Points := preload("res://scripts/party/party_points.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Rewards := preload("res://scripts/party/party_rewards.gd")
const Looks := preload("res://scripts/party/party_looks.gd")
const Picker := preload("res://scripts/party/party_picker.gd")
const FreshRule := preload("res://scripts/join/fresh_rule.gd")
const Limits := preload("res://scripts/limits.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseEnd := preload("res://scripts/house/house_end.gd")
const Sides := preload("res://scripts/party/party_sides.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## A phone is told the phase by its place here (Message.PARTY_PHASES), so a new one only ever goes last.
enum Phase { LOBBY, CARD, GAME, RESULTS, BOARD, END, REWARD, GOAL, TEAMS }

## The big screen as an actor: not a player, so it has no player number.
const SCREEN := -1
## No player and not the big screen: nobody leads, or the party paused itself.
const NOBODY := -2
const LENGTHS: Array[int] = [3, 5, Limits.MOST_GAMES]
const START_LENGTH := 5
## How long the get-ready card shows before the game starts by itself.
const CARD_MS := 3000
## How long a game's reward is shown in the town, unless "Go on" ends it sooner: the moment's camera is back at the
## whole town after about 6.6 s.
const REWARD_MS := 8000
## How long the goal is shown before the first card, unless "Go on" ends it sooner.
const GOAL_MS := 5000
## The goal's first moment, in which "Go on" does nothing: what to play for is seen at least this long.
const GOAL_FRESH_S := 1.2
## After this long away a lobby player is removed: the place is free and Start no longer waits for them.
const LOBBY_AWAY_MS := Limits.LOBBY_KEPT_MS
## Seats are numbered from 1, as the codec carries them.
const SEATS := Limits.SEATS

## A save is due: at Start (and Play again) and after each game's points or skip.
signal save_due

var phase := Phase.LOBBY
var paused := false
## The player number of who paused, SCREEN, or NOBODY when the party paused itself.
var paused_by := NOBODY
## Goes up on every phase change, pause and go-on and never goes back: a request made for an older one is dropped.
var turn := 0
var length := START_LENGTH
## The list of games by Result.Game number, made at Start: game n is kinds[n % size]. Before Start, what is offered.
var kinds: Array[int] = []
## What this host can run.
var offered: Array[int] = []
## More's "Games": the ids that may be picked; empty for all.
var allowed: Array[int] = []
var games_played := 0
var highest_number := 0
var players: Array[Player] = []
## More's "One team": everybody builds on one board and nobody picks a side. The host sets it from the setup file.
var one_team := false
## The party's chance that outlives a restart: drawn at Start, and the deal of the sides follows from it.
var party_seed := 0
## Who stands where in the coming or running team game, in player order: 0 Left, 1 Right; else empty.
var sides: PackedInt32Array:
	get:
		return _sides.in_order
## The same by player number, for what the phones are told.
var pick_of: Dictionary[int, int]:
	get:
		return _sides.of_number
## How long the card has run; time paused or with nobody here does not count.
var card_ms := 0
## This party's length of the reward; REWARD_MS unless set before the game ends.
var reward_length_ms := REWARD_MS
## How long the reward has shown, counted as the card's time is.
var reward_ms := 0
## This party's length of the goal: party_host.gd sets GOAL_MS. 0, as here, takes start straight to the card.
var goal_length_ms := 0
## How long the goal has shown. It runs with nobody here too: the goal waits for no phone.
var goal_ms := 0
## The numbers of the players the latest game gave a trophy or statue. Not saved, as `gains` is not: a restored party
## never opens on the reward.
var rewarded: Array[int] = []
## What the latest game gave, by player number.
var gains: Dictionary[int, int] = {}
## The latest game's result, for its places; null when the latest game gave none. Not saved: a restored party opens on
## the board, which shows points only.
var last_result: Result
## A finished game's result while its ending still shows; else null.
var ending: Result
## The first moment of the reward, goal and sides' page takes no press; its time stands while paused.
var _page_fresh := FreshRule.new()
var _sides := Sides.new()
var _rng: RandomNumberGenerator


func _init(can_run: Array[int], rng: RandomNumberGenerator) -> void:
	offered = can_run.duplicate()
	kinds = can_run.duplicate()
	_rng = rng


## The phone on this seat of the link, whose number is the player's too: a new player, or the one of that number back.
## Null outside the lobby, for a number or seat that cannot be, or when somebody who is here has the seat.
func join(seat: int, number: int) -> Player:
	if phase != Phase.LOBBY or seat < 1 or seat > SEATS or number < 1:
		return null
	var joiner := player(number)
	# With every seat from 1 to SEATS single, this also keeps the party at SEATS players.
	for other in players:
		if other != joiner and other.seat == seat and other.here:
			return null
	# The link gives a seat away only once it has let its player go, so the party does too.
	for i in range(players.size() - 1, -1, -1):
		if players[i] != joiner and players[i].seat == seat:
			players.remove_at(i)
	if joiner == null:
		joiner = Player.new()
		joiner.number = number
		highest_number = maxi(highest_number, number)
		Looks.give(joiner, players)
		players.append(joiner)
	joiner.seat = seat
	joiner.here = true
	joiner.away_ms = 0
	return joiner


## A player picks a color and a toy. False, and nothing changed, outside the lobby, for a number nobody has, or for
## what Looks.wish refuses, which also says what a `remembered` look keeps.
func wish(number: int, picked: PlayerLook, remembered := false) -> bool:
	var wisher := player(number)
	if phase != Phase.LOBBY or wisher == null:
		return false
	return Looks.wish(players, wisher, picked, remembered)


func player(number: int) -> Player:
	for candidate in players:
		if candidate.number == number:
			return candidate
	return null


## The player's connection came or went.
func set_here(number: int, here: bool) -> void:
	var changed := player(number)
	if changed == null or changed.here == here:
		return
	changed.here = here
	changed.away_ms = 0
	if not here:
		_sides.away(number)


func anyone_here() -> bool:
	return leader() != NOBODY


## The first player here in seat order.
func leader() -> int:
	var first: Player = null
	for candidate in players:
		if candidate.here and (first == null or candidate.seat < first.seat):
			first = candidate
	return NOBODY if first == null else first.number


func everyone_ready() -> bool:
	return players.all(func(candidate: Player) -> bool: return candidate.ready)


## Whether game time passes: on the card and in the game, not paused, with somebody here.
func is_running() -> bool:
	return (phase == Phase.CARD or phase == Phase.GAME) and not paused and anyone_here()


## The kind of the game on the card or being played; on the board, of the next one.
func kind() -> int:
	return kinds[games_played % kinds.size()]


func champions() -> Array[int]:
	return Points.champions(players)


## Who the end's crown is for: the champions. Alone nobody is beaten, so there the tower wins by reaching the crown,
## however early the party ended.
func crowned() -> Array[int]:
	if players.size() != 1:
		return champions()
	var crown: Array[int] = [players[0].number]
	if not HouseEnd.reaches(HouseFloor.parts_of(Entry.floors(players[0].entries)), length):
		crown.clear()
	return crown


func set_length(games: int) -> bool:
	if phase != Phase.LOBBY or not LENGTHS.has(games):
		return false
	length = games
	return true


func set_ready(number: int, ready: bool) -> void:
	if player(number) != null:
		player(number).ready = ready


func step(delta_ms: int) -> void:
	for candidate in players:
		if not candidate.here:
			candidate.away_ms += delta_ms
	# A game with nobody here pauses itself. Judged here and not as each phone goes: a phone that rejoins over its open
	# connection is gone and back within one step of the host.
	if phase == Phase.GAME and not paused and not anyone_here() and not count_ending():
		pause(NOBODY)
	if phase == Phase.LOBBY:
		_remove_away(LOBBY_AWAY_MS)
	elif phase == Phase.CARD and is_running():
		card_ms += delta_ms
		if card_ms >= CARD_MS:
			_enter(Phase.GAME)
	elif phase == Phase.REWARD and not paused:
		_step_reward(delta_ms)
	elif phase == Phase.GOAL and not paused:
		_step_goal(delta_ms)
	elif phase == Phase.TEAMS and not paused:
		_page_fresh.step(delta_ms / 1000.0)
		if Sides.settled(players):
			next_step()


## Start and Play again: points from 0, a new list of games, then the goal or the first round.
func start() -> void:
	_clear_points()
	party_seed = _rng.randi()
	var list_chance := RandomNumberGenerator.new()
	list_chance.seed = party_seed
	kinds = Picker.list(offered, allowed, players.size(), length, list_chance)
	if goal_length_ms > 0:
		_enter(Phase.GOAL)
	else:
		_to_round()
	save_due.emit()


func pick(number: int, side: int) -> void:
	_sides.tap(number, side)


## Takes the game's result, once: only in a game that is not paused.
func game_done(result: Result) -> bool:
	if phase != Phase.GAME or paused:
		return false
	ending = null
	gains = Points.award(players, result, games_played == length - 1)
	rewarded = Rewards.give(players, result)
	last_result = result
	games_played += 1
	_enter(Phase.RESULTS)
	save_due.emit()
	return true


## Gives a finished game its points before the party leaves it, also while paused. False when there is none.
func count_ending() -> bool:
	paused = paused and ending == null
	return ending != null and game_done(ending)


## The game is over for the party: it counts as played and gives nothing.
func skip() -> void:
	_forget_last_game()
	games_played += 1
	_enter(Phase.END if games_played >= length else Phase.BOARD)
	save_due.emit()


## From the goal to the first round and from the sides' page to its card; from the results to the reward, if the game
## gave floors; from there, or without them, to the board or the end; and from the board to the next round.
func next_step() -> void:
	if phase == Phase.BOARD or phase == Phase.GOAL:
		_to_round()
	elif phase == Phase.TEAMS:
		_enter(Phase.CARD)
	elif phase == Phase.RESULTS and has_reward():
		_enter(Phase.REWARD)
	else:
		_enter(Phase.END if games_played >= length else Phase.BOARD)


## Whether the latest game has a moment to show: every counted game gives everybody a floor, also one nobody won.
func has_reward() -> bool:
	return reward_length_ms > 0 and not gains.is_empty()


## One press of `actor` on a page that takes none in its first moment: false there.
func take_press(actor: int) -> bool:
	return not _page_fresh.press(actor)


func pause(by: int) -> void:
	paused = true
	paused_by = by
	turn += 1


func go_on() -> void:
	paused = false
	paused_by = NOBODY
	turn += 1


## For a restored party, once save_due is connected: the raised turn has to be saved, or nothing until the next game
## would keep a second restart from handing out the same turns again.
func resume() -> void:
	save_due.emit()


func end_party() -> void:
	_enter(Phase.END)


## New party: the lobby opens and everybody who is here stays.
func fresh() -> void:
	_remove_away(0)
	for candidate in players:
		candidate.ready = false
	_clear_points()
	_enter(Phase.LOBBY)


func _enter(next: Phase) -> void:
	phase = next
	paused = false
	paused_by = NOBODY
	card_ms = 0
	reward_ms = 0
	goal_ms = 0
	# Seen as gone first, so that the sides' page right after the goal gets its own wait.
	_page_fresh.see(null)
	if _is_shown_page(next):
		_page_fresh.see(self, GOAL_FRESH_S if next == Phase.GOAL else FreshRule.END_FRESH_S)
	elif next == Phase.TEAMS:
		_page_fresh.see(self)
	turn += 1


## A game's way in: the sides' page where there are two to pick from and somebody to wait for, else the card.
func _to_round() -> void:
	_sides.deal(players, kinds, games_played, party_seed, one_team)
	_enter(Phase.TEAMS if _sides.has_choice() and not Sides.settled(players) else Phase.CARD)


## A page that stays for its own time and takes no "Next" at first.
func _is_shown_page(shown: Phase) -> bool:
	return shown == Phase.REWARD or shown == Phase.GOAL


func _step_goal(delta_ms: int) -> void:
	_page_fresh.step(delta_ms / 1000.0)
	goal_ms += delta_ms
	if goal_ms >= goal_length_ms:
		next_step()


func _step_reward(delta_ms: int) -> void:
	_page_fresh.step(delta_ms / 1000.0)
	# Like the card, its time waits while nobody is here to see it.
	if anyone_here():
		reward_ms += delta_ms
		if reward_ms >= reward_length_ms:
			next_step()


func _clear_points() -> void:
	games_played = 0
	_sides.clear()
	_forget_last_game()
	for candidate in players:
		candidate.points = 0
		candidate.rewards.clear()
		candidate.entries.clear()


func _forget_last_game() -> void:
	gains.clear()
	rewarded.clear()
	last_result = null


func _remove_away(at_least_ms: int) -> void:
	for i in range(players.size() - 1, -1, -1):
		if not players[i].here and players[i].away_ms >= at_least_ms:
			players.remove_at(i)
