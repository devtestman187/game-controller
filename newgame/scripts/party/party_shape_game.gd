## The Shape Race as a game in the party: a match of the party's sides, stepped by the host only. From its start until
## the first step it is under way and getting ready, with no match; then the big screen's layout and the match are
## there, and 3-2-1 and the clock. The big screen reads `game_match`, `layout`, `events` and `count_left_ms` and draws
## them.
extends "res://scripts/party/party_game.gd"

const Match := preload("res://scripts/shape/shape_match.gd")
const Big := preload("res://scripts/shape/shape_big_layout.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const KeptLoader := preload("res://scripts/party/kept_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const ShapeEvent := preload("res://scripts/shape/shape_event.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const HostRace := preload("res://scripts/join/host_race.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const Puzzles := preload("res://scripts/party/party_puzzles.gd")
const Teams := preload("res://scripts/party/party_teams.gd")
const PartyShape := preload("res://scripts/party/party_shape.gd")
const Seats := preload("res://scripts/party/party_shape_seats.gd")

const KIND := Result.Game.SHAPE_RACE
## The match's step, at the picture rate of a big screen.
const STEP_S := 1.0 / 60.0
## The 3-2-1 before the clock runs, at the start and after a pause.
const COUNT_MS := 3000
## How long the boards stay up before the results: as long as a finished picture takes to come to life (the reveal's
## length), else a short look.
const ALIVE_MS := 6000
const LOOK_MS := 1500
## A side of this many gets no picture with fewer pieces, so that each hand places two or more (the plan).
const MANY_HANDS := 3
const MANY_HANDS_PIECES := 8


## What a game is made of: known from the start or from the card, the match itself only once the search is done.
class Plan:
	var puzzle: Puzzle
	var deal_seed: int
	var numbers: Array[int] = []
	var side_of := PackedInt32Array()
	## The rest of what the picture was picked by.
	var one_team: bool
	var choice: String
	## How many floors the towers had: one is only ever added, or all are cleared for a new party.
	var floors: int


## Who stands where, in player order: 0 Left, 1 Right; and whether everybody builds on one board. The party's to say.
var sides := PackedInt32Array()
var one_team := false
## The big screen's size and safe part, in px, and whether it is a phone.
var view := Vector2(1920, 1080)
var safe := Rect2(Vector2.ZERO, Vector2(1920, 1080))
var phone := false
var loader: Loader = KeptLoader.new()
## Null while the game gets ready.
var layout: Big
## Null while the game gets ready.
var game_match: Match
var count_left_ms := 0
## What is left of the look at the boards after the match.
var ending_left_ms := 0
## What happened in the last picture, and on which side (-1 for the clock).
var events: Array[ShapeEvent] = []
var event_sides := PackedInt32Array()
## How often a picture was picked.
var plans_made := 0

var _server: HostServer
var _seats := Seats.new()
var _plan: Plan
var _on := false
var _held := false
var _owed_s := 0.0
var _result: Result
var _puzzle_choice := SetupFile.PUZZLES_START
var _time_s := SetupFile.PUZZLE_TIME_START_S
var _hand := Message.hand()


func open(server: HostServer) -> void:
	_server = server


func read_choices() -> void:
	var setup := SetupFile.new()
	_puzzle_choice = setup.puzzles()
	_time_s = setup.puzzle_time_s()


func on_screen(screen_view: Vector2, screen_safe: Rect2, screen_phone: bool) -> void:
	view = screen_view
	safe = screen_safe
	phone = screen_phone


func stand(of_sides: PackedInt32Array, together: bool) -> void:
	# A copy, as the party goes on changing its own; told in every picture, so only when they differ.
	if sides != of_sides:
		sides = of_sides.duplicate()
	one_team = together


func ahead(players: Array[Player], draw: Callable) -> void:
	if not _on and not players.is_empty() and not _plan_fits(players):
		_make_plan(players, draw.call())


func drop_ahead() -> void:
	if not _on:
		_abandon()


func start(players: Array[Player], game_seed: int) -> bool:
	if players.is_empty():
		return false
	if not _plan_fits(players) and not _make_plan(players, game_seed):
		return false
	# Sides may have changed since the picture was picked.
	_plan.side_of = _side_of(_plan.numbers, _plan.deal_seed)
	_on = true
	_result = null
	game_match = null
	layout = null
	_owed_s = 0.0
	count_left_ms = 0
	ending_left_ms = 0
	_seats.renew()
	return true


func under_way() -> bool:
	return _on


func stop() -> void:
	_on = false
	_abandon()
	game_match = null
	layout = null
	_result = null
	count_left_ms = 0
	ending_left_ms = 0
	events.clear()
	event_sides.clear()


## The id of the picture picked, "" with none.
func planned_puzzle() -> String:
	return "" if _plan == null else _plan.puzzle.id


func step(delta_ms: int, exact_s: float) -> void:
	_seats.pass_time(delta_ms)
	if not _on:
		return
	events.clear()
	event_sides.clear()
	if game_match == null:
		_build()
	if _held:
		# Nothing that is pressed now is meant for the game.
		_seats.drain()
	else:
		_advance(delta_ms, HostRace.seconds_of(delta_ms, exact_s))
	_tell()


func hold(paused: bool, playing: bool) -> void:
	_held = paused or not playing
	# The party left the game, by whatever way: the look is over at once, or its evening would stay under the results.
	if not playing:
		ending_left_ms = 0


## A count again before the clock and the hands go on.
func go_on() -> void:
	if game_match != null and game_match.phase == Match.Phase.PLAYING:
		count_left_ms = COUNT_MS


func input(seat: int, message: Message) -> void:
	_seats.hear(seat, message)


func came(seat: int, number: int) -> void:
	_seats.came(seat, number, game_match != null)
	var index := _index_of(number)
	if game_match != null and index >= 0:
		game_match.come_back(index)


func gone(seat: int) -> void:
	var index := _index_of(_seats.number_at(seat))
	_seats.gone(seat)
	if game_match != null and index >= 0:
		game_match.leave(index)


## There as soon as the match is decided, so that it counts if the party leaves during the look at the boards.
func result(_players: Array[Player]) -> Result:
	return _result


## Over once the look at the boards is.
func is_over() -> bool:
	return _result != null and ending_left_ms == 0


# Decided as the match ends: who leaves while the picture comes to life was there for the whole game.
func _decide() -> void:
	var away: Array[int] = []
	for number in _plan.numbers:
		if _seats.seat_of(number) == 0:
			away.append(number)
	var decided := PartyShape.side_result(_plan.numbers, _plan.side_of, game_match, away)
	_result = decided
	ending_left_ms = ALIVE_MS if decided.finished else LOOK_MS


func _index_of(number: int) -> int:
	return -1 if _plan == null else _plan.numbers.find(number)


# Whether there is a plan and it was made from what holds now: a change of any of it asks for a new one. Who stands on
# which side is not in it, as the picture is the same for all of them: a change of side while sides are picked picks
# nothing anew. Asked in every picture of the sides' page and the card, so it builds nothing.
func _plan_fits(players: Array[Player]) -> bool:
	if _plan == null or _plan.one_team != one_team or _plan.choice != _puzzle_choice \
			or _plan.numbers.size() != players.size() or _plan.floors != _floors(players):
		return false
	for i in players.size():
		if _plan.numbers[i] != players[i].number:
			return false
	return true


func _floors(players: Array[Player]) -> int:
	var count := 0
	for player in players:
		count += player.entries.size()
	return count


# The puzzles the towers show, the newest last.
func _used(players: Array[Player]) -> Array[String]:
	var used: Array[String] = []
	for player in players:
		for i in player.entries.size():
			var id := player.entries[i].puzzle
			if id != "":
				used.erase(id)
				used.append(id)
	return used


# False when there is no picture to play.
func _make_plan(players: Array[Player], game_seed: int) -> bool:
	_abandon()
	var plan := Plan.new()
	plan.one_team = one_team
	plan.choice = _puzzle_choice
	plan.floors = _floors(players)
	plan.deal_seed = game_seed
	for player in players:
		plan.numbers.append(player.number)
	plan.side_of = _side_of(plan.numbers, game_seed)
	var most := maxi(plan.side_of.count(0), plan.side_of.count(1))
	var rng := RandomNumberGenerator.new()
	rng.seed = game_seed
	var least := MANY_HANDS_PIECES if most >= MANY_HANDS else 0
	var id := Puzzles.pick_unused(_puzzle_choice, _used(players), least, rng, loader)
	plan.puzzle = null if id == "" else loader.load_puzzle(id)
	if plan.puzzle == null:
		return false
	_plan = plan
	plans_made += 1
	return true


# The party's sides; all on one with "One team" or one player. Sides that would leave a board without a hand are
# dealt here instead, as a board nobody is at would wait for ever.
func _side_of(numbers: Array[int], game_seed: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(numbers.size())
	if one_team or numbers.size() < 2:
		return out
	if sides.size() == numbers.size() and sides.has(0) and sides.has(1):
		return sides.duplicate()
	var teams := Teams.new(numbers, game_seed, 0)
	for i in numbers.size():
		out[i] = teams.side_of(numbers[i])
	return out


func _abandon() -> void:
	_plan = null


func _build() -> void:
	layout = Big.of(_plan.puzzle, view, safe, 2 if _plan.side_of.has(1) else 1, phone)
	var tuning := Tuning.new()
	tuning.clock_s = _time_s
	game_match = Match.new(_plan.puzzle, _plan.deal_seed, _plan.side_of, tuning, layout.frames)
	for i in _plan.numbers.size():
		if _seats.seat_of(_plan.numbers[i]) == 0:
			game_match.leave(i)
	count_left_ms = COUNT_MS


func _advance(delta_ms: int, seconds: float) -> void:
	if _result != null:
		ending_left_ms = maxi(0, ending_left_ms - delta_ms)
	if count_left_ms > 0 or game_match.phase != Match.Phase.PLAYING:
		count_left_ms = maxi(0, count_left_ms - delta_ms)
		_owed_s = 0.0
		_seats.drain()
		return
	# A stalled picture makes up no more than one long step.
	_owed_s = minf(_owed_s + seconds, Constants.MAX_STEP_S)
	while _owed_s >= STEP_S - 0.000001 and game_match.phase == Match.Phase.PLAYING:
		_owed_s -= STEP_S
		var controls: Array[Controls] = []
		for i in _plan.numbers.size():
			controls.append(_seats.controls(_plan.numbers[i], game_match.hand_of(i).grab_down))
		events.append_array(game_match.step(STEP_S, controls))
		event_sides.append_array(game_match.event_sides)
	if game_match.phase == Match.Phase.OVER:
		_decide()


# Every phone is told its hand; the server sends it only when it changed.
func _tell() -> void:
	if _server == null or _plan == null:
		return
	for i in _plan.numbers.size():
		var seat := _seats.seat_of(_plan.numbers[i])
		if seat != 0:
			_fill_hand(i)
			_server.send_hand(seat, _hand)


func _fill_hand(index: int) -> void:
	_hand.phase = Message.PHASE_WAIT
	_hand.holding = false
	_hand.side = _plan.side_of[index]
	_hand.rgb = 0
	_hand.heavy = Message.HEAVY_LIGHT
	if game_match == null:
		return
	_hand.phase = Message.PHASE_DONE if game_match.phase == Match.Phase.OVER \
		else Message.PHASE_COUNT if count_left_ms > 0 else Message.PHASE_RACE
	var hand := game_match.hand_of(index)
	if hand.held >= 0:
		_hand.holding = true
		# 0xRRGGBB, without the alpha.
		_hand.rgb = game_match.board_of(index).puzzle.pieces[hand.held].color.to_rgba32() >> 8
		_hand.heavy = hand.weight
