## Plays one seeded party by numbers: random asks from anyone, drops and returns, joins, restarts from the save, and
## games from a stand-in that knows who was away. After every step the party's invariants are checked, against points
## and rewards worked out from the plan's tables. The rewards are shown for 8 s, so that their phase is played too.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Save := preload("res://scripts/party/party_save.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Checks := preload("res://tests/party_driver_checks.gd")

## Enough for most parties of 7 games with 8 players to reach the end once.
const STEPS := 150
const NAMES: Array[String] = ["Ace", "Banjo", "Bubbles", "Cookie", "Dash", "Dino", "Fox", "Jelly", "Lucky", "Moon",
		"Pepper", "Pickle", "Rocket", "Star", "Tiger", "Zippy"]
## The plan's tables, written out again so that the scripts' own constants are not the expected values.
const PLACES: Array[int] = [3, 2, 1, 1]


## What a run of parties found: the first failure of each rule, and how often things happened.
class Report extends RefCounted:
	var broken: Dictionary[String, String] = {}
	var counts: Dictionary[String, int] = {}

	func count(what: String) -> void:
		counts[what] = counts.get(what, 0) + 1


var _seed: int
var _step := 0
var _rng := RandomNumberGenerator.new()
var _party: Party
var _report: Report
## The points each player number should have.
var _ledger: Dictionary[int, int] = {}
var _highest := 0
var _save: Dictionary = {}
var _saves := 0
## Players whose car crossed the line while their phone was here, in the game being played.
var _crossed: Array[int] = []
var _reached_end := false
## The rewards' texts each player number should have, and what the latest game counted gave.
var _reward_ledger: Dictionary[int, Array] = {}
var _latest: Dictionary[int, String] = {}
## This step left a phase for a reason that shows no reward: a restart or "End".
var _jumped := false


func _init(party_seed: int, report: Report) -> void:
	_seed = party_seed
	_report = report


func run() -> void:
	_rng.seed = _seed
	_set_up()
	for i in STEPS:
		_step = i
		var before := _snapshot(_party)
		var saves_before := _saves
		_jumped = false
		var expected := _act()
		# The host steps the party in every picture; that step is where a game with nobody here pauses.
		_party.step(0)
		_check_step(before, expected, _saves - saves_before)


func _set_up() -> void:
	var chance := RandomNumberGenerator.new()
	chance.seed = _seed
	var offered: Array[int] = [Result.Game.RALLY]
	if _seed % 3 != 0:
		offered.append(Result.Game.SHAPE_RACE)
	_party = Party.new(offered, chance)
	_party.save_due.connect(_on_save_due)
	_party.reward_length_ms = Checks.REWARD_MS
	for i in 1 + _seed % 8:
		_join(_rng.randi_range(1, Party.SEATS))


func _on_save_due() -> void:
	_saves += 1
	_save = Save.to_data(_party)


func _fail(rule: String, what: String) -> void:
	_report.count("broken")
	if not _report.broken.has(rule):
		_report.broken[rule] = "seed %d step %d: %s" % [_seed, _step, what]


func _want(rule: String, got: Variant, want: Variant, what: String) -> void:
	if typeof(got) != typeof(want) or got != want:
		_fail(rule, "%s: got %s, want %s" % [what, got, want])


## Does one random thing. Returns what it must have done: "same" (nothing changed) and "saves".
func _act() -> Dictionary[String, int]:
	var roll := _rng.randi_range(0, 99)
	if roll < 34:
		return _sensible()
	if roll < 56:
		return _random_ask()
	if roll < 63:
		_party.step(30000 if _rng.randi_range(0, 9) == 0 else _rng.randi_range(0, 4000))
	elif roll < 72:
		_set_someone(false)
	elif roll < 85:
		_set_someone(true)
	elif roll < 89:
		return _join(_rng.randi_range(0, Party.SEATS + 1))
	elif roll < 91:
		return _ask(_lead(), Asks.What.PAUSE if _rng.randi_range(0, 1) == 0 else Asks.What.SKIP, _party.turn)
	elif roll < 94:
		_cross()
	elif roll < 96:
		return _restore()
	elif roll < 97:
		var length := _rng.randi_range(0, 8)
		var fits := _party.phase == Party.Phase.LOBBY and [3, 5, 7].has(length)
		_want("phase", _party.set_length(length), fits, "set_length taken")
		return {"same": 0 if fits else 1, "saves": 0}
	else:
		return _finish_game()
	return {"same": 0, "saves": 0}


## The leader, or half the time the big screen.
func _lead() -> int:
	var number := _party.leader()
	return Party.SCREEN if number == Party.NOBODY or _rng.randi_range(0, 1) == 0 else number


## The obvious next thing, so that parties get somewhere.
func _sensible() -> Dictionary[String, int]:
	var turn := _party.turn
	if _party.paused:
		return _ask(_lead(), Asks.What.GO_ON, turn)
	match _party.phase:
		Party.Phase.LOBBY:
			for player in _party.players:
				if player.here and not player.ready:
					return _ask(player.number, Asks.What.READY, turn)
			return _ask(_lead(), Asks.What.START, turn)
		Party.Phase.CARD:
			_party.step(Checks.CARD_MS)
		Party.Phase.GAME:
			return _finish_game()
		Party.Phase.REWARD:
			# Half the time a press, which its first moment lets pass; else time, which ends it too.
			if _rng.randi_range(0, 1) == 0:
				_party.step(2000)
			else:
				return _ask(_lead(), Asks.What.NEXT, turn)
		Party.Phase.END:
			return _ask(_lead(), Asks.What.FRESH if _rng.randi_range(0, 2) == 0 else Asks.What.AGAIN, turn)
		_:
			return _ask(_lead(), Asks.What.NEXT, turn)
	return {"same": 0, "saves": 0}


func _random_ask() -> Dictionary[String, int]:
	var actors: Array[int] = [Party.SCREEN, Party.NOBODY, 999]
	for player in _party.players:
		actors.append_array([player.number, player.number])
	var turn := _party.turn
	var age := _rng.randi_range(0, 3)
	if age == 0:
		turn = _rng.randi_range(0, maxi(_party.turn - 1, 0)) if _party.turn > 0 else -1
	elif age == 1:
		turn = _party.turn + _rng.randi_range(1, 3)
	return _ask(actors[_rng.randi_range(0, actors.size() - 1)], _rng.randi_range(0, 9) as Asks.What, turn)


func _ask(actor: int, what: Asks.What, turn: int) -> Dictionary[String, int]:
	var current := turn == _party.turn
	var asker: Player = _party.player(actor)
	var present := actor == Party.SCREEN or (asker != null and asker.here)
	var phase := _party.phase
	var done := Asks.take(_party, actor, what, turn)
	if not done:
		return {"same": 1, "saves": 0}
	if not current:
		_fail("turn", "a request with turn %d was taken at turn %d" % [turn, _party.turn])
	if not present:
		_fail("actor", "a request from %d, who is not here, was taken" % actor)
	_jumped = what == Asks.What.END
	if phase == Party.Phase.REWARD and what == Asks.What.NEXT:
		_report.count("reward_next")
	var saves := 0
	match what:
		Asks.What.START, Asks.What.AGAIN:
			_ledger.clear()
			_reward_ledger.clear()
			saves = 1
		Asks.What.FRESH:
			_ledger.clear()
			_reward_ledger.clear()
			# New party deletes the file.
			_save = {}
			_report.count("fresh")
		Asks.What.SKIP:
			_report.count("skips")
			saves = 1
	if what == Asks.What.AGAIN and phase == Party.Phase.END:
		_report.count("again")
	return {"same": 0, "saves": saves}


func _set_someone(here: bool) -> void:
	var those := _party.players.filter(func(p: Player) -> bool: return p.here != here)
	if not those.is_empty():
		var one: Player = those[_rng.randi_range(0, those.size() - 1)]
		_party.set_here(one.number, here)
		_report.count("returns" if here else "drops")


func _join(seat: int) -> Dictionary[String, int]:
	# A player who is away gives up the seat to the newcomer; one who is here does not.
	var free := _party.players.all(func(p: Player) -> bool: return p.seat != seat or not p.here)
	var fits := _party.phase == Party.Phase.LOBBY and seat >= 1 and seat <= Party.SEATS and free
	var joiner: Player = _party.join(seat, _highest + 1)
	_want("numbers", joiner != null, fits, "join at seat %d taken" % seat)
	if joiner == null:
		return {"same": 1, "saves": 0}
	if joiner.number <= _highest:
		_fail("numbers", "a new player got number %d, want above %d" % [joiner.number, _highest])
	_report.count("joins")
	_highest = maxi(_highest, joiner.number)
	joiner.name = NAMES[joiner.number % NAMES.size()]
	return {"same": 0, "saves": 0}


func _cross() -> void:
	if _party.phase != Party.Phase.GAME or _party.paused:
		return
	for player in _party.players:
		if player.here and not _crossed.has(player.number) and _rng.randi_range(0, 1) == 0:
			_crossed.append(player.number)


## The stand-in game's result: whoever crossed the line first, the rest by chance; away unless here at the finish.
func _result() -> Result:
	var result := Result.new()
	var numbers: Array[int] = []
	for player in _party.players:
		numbers.append(player.number)
		if not player.here and not _crossed.has(player.number):
			result.away.append(player.number)
	var rest := numbers.filter(func(n: int) -> bool: return not _crossed.has(n))
	if numbers.size() == 1:
		for i in 3:
			rest.append(Player.COMPUTER)
	for i in range(rest.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var held: int = rest[i]
		rest[i] = rest[j]
		rest[j] = held
	result.kind = _party.kind() as Result.Game
	result.finished = _rng.randi_range(0, 1) == 0
	# A Shape Race always says which puzzle it was; a statue is saved with its id.
	result.puzzle = "house" if result.kind == Result.Game.SHAPE_RACE else ""
	if result.kind == Result.Game.RALLY:
		result.places.assign(_crossed + rest)
	elif numbers.size() == 1:
		result.places = numbers
	else:
		_make_teams(result, numbers)
	return result


func _make_teams(result: Result, numbers: Array[int]) -> void:
	if _rng.randi_range(0, 2) == 0:
		result.teams = Result.Teams.TOGETHER
		result.sides.append(PackedInt32Array(numbers))
		return
	result.teams = Result.Teams.SIDES
	result.sides.append(PackedInt32Array(numbers.slice(0, numbers.size() / 2)))
	result.sides.append(PackedInt32Array(numbers.slice(numbers.size() / 2)))
	result.winner = _rng.randi_range(Result.DRAW, 1)


## The plan's "Points", worked out apart from party_points.gd.
func _expected_gains(result: Result, last_game: bool) -> Dictionary[int, int]:
	var due: Dictionary[int, int] = {}
	if result.teams == Result.Teams.SIDES:
		for side in 2:
			for number in result.sides[side]:
				due[number] = 2 if result.winner == Result.DRAW else (3 if result.winner == side else 1)
	elif result.teams == Result.Teams.TOGETHER:
		for number in result.sides[0]:
			due[number] = 3 if result.finished else 1
	elif result.kind == Result.Game.RALLY:
		var place := 0
		for number in result.places:
			if result.away.has(number):
				continue
			if number != Player.COMPUTER:
				due[number] = PLACES[place] if place < PLACES.size() else 1
			place += 1
	else:
		due[result.places[0]] = 3 if result.finished else 1
	for number in result.away:
		due[number] = 1
	if last_game:
		for number: int in due:
			due[number] *= 2
	return due


func _finish_game() -> Dictionary[String, int]:
	var playing := _party.phase == Party.Phase.GAME and not _party.paused
	var result := _result()
	var due := _expected_gains(result, _party.games_played == _party.length - 1)
	# Added before the call, so that the save taken inside it has a ledger to agree with.
	if playing:
		for number: int in due:
			_ledger[number] = _ledger.get(number, 0) + due[number]
		_count_rewards(result)
	_want("points", _party.game_done(result), playing, "game result taken")
	if not playing:
		return {"same": 1, "saves": 0}
	_want("points", _party.gains, due, "gains of game %d" % _party.games_played)
	_report.count("games")
	if not result.away.is_empty():
		_report.count("away_results")
	return {"same": 0, "saves": 1}


## Into the ledger, before the save that is taken with the game.
func _count_rewards(result: Result) -> void:
	_latest = Checks.rewards_of(result)
	for number: int in _latest:
		var held: Array = _reward_ledger.get(number, [])
		held.append(_latest[number])
		_reward_ledger[number] = held
		# "statue:house" counts as a statue.
		_report.count(_latest[number].get_slice(":", 0))


## The host restarts: the party is rebuilt from the latest save, every other time through JSON text.
func _restore() -> Dictionary[String, int]:
	if _save.is_empty():
		return {"same": 1, "saves": 0}
	var data := _save
	if _rng.randi_range(0, 1) == 0:
		data = JSON.parse_string(JSON.stringify(_save))
		_report.count("json_restores")
	var chance := RandomNumberGenerator.new()
	chance.seed = _seed + _step
	var restored := Save.from_data(data, chance)
	if restored == null:
		_fail("restore", "the party's own save was refused")
		return {"same": 1, "saves": 0}
	_want("restore", restored.turn, int(_save["turn"]) + 1000, "turn after restore")
	_want("restore", restored.games_played, int(_save["played"]), "games played after restore")
	_want("restore", restored.length, int(_save["length"]), "length after restore")
	_want("restore", restored.highest_number, _highest, "highest number after restore")
	var saved_players: Array = _save["players"]
	_want("restore", restored.players.size(), saved_players.size(), "players after restore")
	_want("restore", restored.players.any(func(p: Player) -> bool: return p.here), false, "anybody here after restore")
	if _party.phase == Party.Phase.REWARD:
		_report.count("reward_restores")
	_jumped = true
	_party = restored
	_party.reward_length_ms = Checks.REWARD_MS
	_party.save_due.connect(_on_save_due)
	_party.resume()
	_report.count("restores")
	return {"same": 0, "saves": 1}


static func _snapshot(party: Party) -> Array:
	var players: Array = []
	for p in party.players:
		var texts: Array = p.rewards.map(func(reward: Reward) -> String: return reward.text())
		players.append([p.number, p.seat, p.name, p.points, p.ready, p.here, p.away_ms, texts])
	return [party.phase, party.paused, party.turn, party.games_played, party.paused_by, party.length,
			party.kinds.duplicate(), party.highest_number, party.card_ms, party.gains.duplicate(), players,
			party.reward_ms, party.rewarded.duplicate()]


func _check_step(before: Array, expected: Dictionary[String, int], saves: int) -> void:
	if _party.phase != Party.Phase.GAME:
		_crossed.clear()
	if _party.phase == Party.Phase.END and before[0] != Party.Phase.END and not _reached_end:
		_reached_end = true
		_report.count("reached_end")
	if expected["same"] == 1:
		_want("unchanged", _snapshot(_party), before, "party after a refused request")
	_want("save", saves, expected["saves"], "saves due")
	_check_phase(before)
	_check_players()
	_check_rewards(before)
	_check_nobody_here()
	_check_ways_on()


func _check_phase(before: Array) -> void:
	if not Party.Phase.values().has(_party.phase):
		_fail("phase", "phase %d" % _party.phase)
	var pausable := [Party.Phase.CARD, Party.Phase.GAME, Party.Phase.RESULTS, Party.Phase.BOARD, Party.Phase.REWARD]
	if _party.paused and not pausable.has(_party.phase):
		_fail("phase", "paused in phase %d" % _party.phase)
	var moved: bool = before[0] != _party.phase or before[1] != _party.paused
	var turn_before: int = before[2]
	if _party.turn < turn_before or (moved and _party.turn == turn_before):
		_fail("turn", "turn went %d to %d, phase or pause changed: %s" % [turn_before, _party.turn, moved])
	if _party.games_played < 0 or _party.games_played > _party.length:
		_fail("games", "games played %d of %d" % [_party.games_played, _party.length])


func _check_players() -> void:
	var numbers: Dictionary[int, bool] = {}
	var seats: Dictionary[int, bool] = {}
	var best := 0
	for p in _party.players:
		if numbers.has(p.number) or seats.has(p.seat) or p.number > _highest or p.seat < 1 or p.seat > Party.SEATS:
			_fail("numbers", "number %d seat %d is doubled or out of range" % [p.number, p.seat])
		numbers[p.number] = true
		seats[p.seat] = true
		_want("points", p.points, _ledger.get(p.number, 0), "points of player %d" % p.number)
		best = maxi(best, _ledger.get(p.number, 0))
	var champions: Array[int] = []
	for p in _party.players:
		if _ledger.get(p.number, 0) == best:
			champions.append(p.number)
	_want("champions", _party.champions(), champions, "champions")


## Each player's rewards are the ledger's, never more than the games played; the reward is shown after exactly the
## games that gave one.
func _check_rewards(before: Array) -> void:
	for p in _party.players:
		var texts: Array = p.rewards.map(func(reward: Reward) -> String: return reward.text())
		_want("rewards", texts, _reward_ledger.get(p.number, []), "rewards of player %d" % p.number)
		if texts.size() > _party.games_played:
			_fail("rewards", "player %d has %d rewards after %d games" % [p.number, texts.size(), _party.games_played])
	var was: int = before[0]
	if _party.phase == Party.Phase.REWARD and was != Party.Phase.REWARD:
		_report.count("reward_shown")
		if was != Party.Phase.RESULTS or _latest.is_empty():
			_fail("reward_phase", "shown from phase %d, the game gave %s" % [was, _latest])
		var numbers := _party.rewarded.duplicate()
		var due := _latest.keys()
		numbers.sort()
		due.sort()
		_want("reward_phase", Array(numbers), due, "who the reward is for")
	var left_results := was == Party.Phase.RESULTS and _party.phase in [Party.Phase.BOARD, Party.Phase.END]
	if left_results and not _jumped and not _latest.is_empty():
		_fail("reward_phase", "a reward of %s was not shown" % [_latest])
	if was == Party.Phase.REWARD and _party.phase != Party.Phase.REWARD:
		_report.count("reward_left")
		if _party.phase == Party.Phase.CARD:
			_fail("reward_phase", "a card right after the reward")


func _check_nobody_here() -> void:
	if _party.players.any(func(p: Player) -> bool: return p.here):
		return
	_report.count("nobody_moments")
	for fault in Checks.nobody_faults(_party):
		_fail("nobody", fault)


func _check_ways_on() -> void:
	var stuck := Checks.way_on_fault(_party)
	if stuck != "":
		_fail("stuck", stuck)
	var alone := Checks.alone_fault(_party)
	if alone != "":
		_fail("alone", alone)
