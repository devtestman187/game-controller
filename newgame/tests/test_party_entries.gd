## Every game gives every player exactly one entry, by the plan's "Rules": the floors of a trophy house are these
## entries, and a player's points are the sum of their stars.
extends "res://tests/party_case.gd"

const Entry := preload("res://scripts/party/party_entry.gd")
const Points := preload("res://scripts/party/party_points.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")

const PARTIES := 500
const LAST_TIMES := 2
## Every kind of result the plan names.
enum Made { RALLY_HUMANS, RALLY_COMPUTERS, SHAPE_ALONE, SIDES, DRAW, TOGETHER }
const PUZZLES: Array[String] = ["lighthouse", "rocket", "fish"]


func _rally(places: Array[int], away: Array[int] = []) -> Result:
	var result := Result.new()
	result.places = places
	result.away = away
	return result


func _shape(number: int, finished: bool, puzzle: String) -> Result:
	var result := _rally([number])
	result.kind = SHAPE
	result.finished = finished
	result.puzzle = puzzle
	return result


## Each entry as [puzzle, stars, double].
func _plain(entries: Array[Entry]) -> Array:
	return entries.map(func(e: Entry) -> Array: return [e.puzzle, e.stars, e.double])


func test_an_entry_is_written_as_puzzle_stars_and_x() -> void:
	eq(Entry.of("lighthouse", 3).text(), "lighthouse3", "a puzzle")
	eq(Entry.of("", 1).text(), "-1", "a Rally")
	eq(Entry.of("rocket", 3, true).text(), "rocket3x", "double")
	eq(Entry.of("", 2, true).text(), "-2x", "a double Rally")


func test_a_written_entry_is_read_back() -> void:
	var cases: Dictionary = {"lighthouse3": ["lighthouse", 3, false], "-1": ["", 1, false],
		"rocket3x": ["rocket", 3, true], "-2x": ["", 2, true]}
	for text: String in cases:
		var read := Entry.of_text(text)
		eq([read.puzzle, read.stars, read.double], cases[text], text)


func test_an_entry_is_one_floor_and_a_double_one_golden_floor_that_counts_two() -> void:
	var floors := Entry.floors([Entry.of("fish", 1), Entry.of("", 3, true)] as Array[Entry])
	var seen := floors.map(func(f: HouseFloor) -> Array: return [f.puzzle, f.stars, f.golden, f.counts()])
	eq(seen, [["fish", 1, false, 1], ["", 3, true, 2]], "oldest first")
	eq(Entry.floors([] as Array[Entry]).size(), 0, "no entries, no floors")


func test_a_game_gives_every_player_in_the_party_one_entry() -> void:
	var party := _at_game(3)
	# Player 3 is in the party and in neither list: 1 star. Player 2 is away: 1 star.
	party.game_done(_rally([1, 2], [2]))
	eq(party.gains, {1: 3, 2: 1, 3: 1} as Dictionary[int, int], "gains")
	eq(_points(party), [3, 1, 1], "points")
	var stars := [3, 1, 1]
	for i in 3:
		eq(_plain(party.players[i].entries), [["", stars[i], false]], "player %d" % (i + 1))


func test_the_last_game_doubles_the_points_and_not_the_stars() -> void:
	var party := _at_card(3)
	for game in 2:
		_ask(party, 1, Asks.What.SKIP)
		_ask(party, 1, Asks.What.NEXT)
	party.step(CARD_MS)
	party.game_done(_shape(1, true, "rocket"))
	# Stars 3, 1, 1 counted twice.
	eq(_points(party), [6, 2, 2], "points")
	eq(_plain(party.players[0].entries), [["rocket", 3, true]], "winner")
	eq(_plain(party.players[2].entries), [["rocket", 1, true]], "not named")


func test_only_a_shape_race_entry_holds_a_puzzle() -> void:
	var party := _at_game(1)
	var rally := _rally([1])
	rally.puzzle = "boat"
	party.game_done(rally)
	eq(_plain(party.players[0].entries), [["", 3, false]], "a Rally")


func test_a_skipped_game_gives_no_entry_and_a_skipped_last_game_doubles_nothing() -> void:
	var party := _at_game(2)
	_finish(party)
	for game in 2:
		_ask(party, Party.SCREEN, Asks.What.NEXT)
		if party.phase == Party.Phase.REWARD:
			party.step(MOMENT_MS)
		if party.phase == Party.Phase.BOARD:
			_ask(party, Party.SCREEN, Asks.What.NEXT)
		_ask(party, 1, Asks.What.SKIP)
	eq(party.phase, Party.Phase.END, "ended")
	for player in party.players:
		eq(player.entries.size(), 1, "one game played")
		eq(player.entries.map(func(e: Entry) -> bool: return e.double), [false], "not double")


func test_play_again_and_new_party_start_with_no_entries() -> void:
	var party := _at_end(2)
	eq(party.players[0].entries.size(), 3, "after three games")
	_ask(party, 1, Asks.What.AGAIN)
	eq(party.players[0].entries.size(), 0, "play again")
	party.step(CARD_MS)
	_finish(party)
	_ask(party, 1, Asks.What.END)
	_ask(party, 1, Asks.What.FRESH)
	eq(party.players[0].entries.size(), 0, "new party")


func test_nobody_is_champion_before_the_first_entry() -> void:
	var party := _at_card(3)
	_ask(party, 1, Asks.What.END)
	eq(party.champions(), [] as Array[int], "ended before the first game")


func test_500_parties_keep_one_entry_a_game_and_points_equal_to_the_stars() -> void:
	var rng := RandomNumberGenerator.new()
	var seen: Dictionary[String, int] = {}
	for party_seed in range(1, PARTIES + 1):
		rng.seed = party_seed
		var broken := _one_party(rng, seen)
		if broken != "":
			check(false, "seed %d: %s" % [party_seed, broken])
			return
	for what: String in ["skipped", "skipped last", "double", "ended early", "unnamed", "away"]:
		check(seen.get(what, 0) >= 20, "%s: only %d" % [what, seen.get(what, 0)])
	for kind: int in Made.values():
		check(seen.get("kind %d" % kind, 0) >= 100, "kind %d: only %d" % [kind, seen.get("kind %d" % kind, 0)])


func _count(seen: Dictionary[String, int], what: String) -> void:
	seen[what] = seen.get(what, 0) + 1


## Plays one made-up party to its end; "" if every step kept the rules, else what broke.
func _one_party(rng: RandomNumberGenerator, seen: Dictionary[String, int]) -> String:
	var party := _party(rng.randi_range(1, 8))
	party.set_length(Party.LENGTHS[rng.randi_range(0, 2)])
	party.reward_length_ms = 0
	party.start()
	var played := 0
	while party.phase != Party.Phase.END:
		if rng.randi_range(0, 19) == 0:
			party.end_party()
			_count(seen, "ended early")
			break
		var last := party.games_played == party.length - 1
		if rng.randi_range(0, 5) == 0:
			party.skip()
			_count(seen, "skipped last" if last else "skipped")
		else:
			party.step(CARD_MS)
			party.game_done(_made_up(party, rng, seen))
			played += 1
			_count(seen, "double" if last else "single")
			if party.gains.size() != party.players.size():
				return "gains for %d of %d" % [party.gains.size(), party.players.size()]
			var broken := _newest_broken(party, last)
			if broken != "":
				return broken
			party.next_step()
		var wrong := _sums_broken(party, played)
		if wrong != "":
			return wrong
		if party.phase == Party.Phase.BOARD:
			party.next_step()
	return _sums_broken(party, played)


func _newest_broken(party: Party, last: bool) -> String:
	for player in party.players:
		var newest: Entry = player.entries.back() if not player.entries.is_empty() else null
		if newest == null or newest.double != last or newest.stars < 1 or newest.stars > 3:
			return "player %d's newest entry" % player.number
	return ""


func _sums_broken(party: Party, played: int) -> String:
	for player in party.players:
		if player.entries.size() != played:
			return "player %d has %d entries after %d games" % [player.number, player.entries.size(), played]
		var sum := 0
		var floors := 0
		for entry in player.entries:
			sum += entry.stars * (LAST_TIMES if entry.double else 1)
			floors += LAST_TIMES if entry.double else 1
		if sum != player.points:
			return "player %d has %d points, entries say %d" % [player.number, player.points, sum]
		var counted := 0
		for floor_made in Entry.floors(player.entries):
			counted += floor_made.counts()
		if counted != floors:
			return "player %d's floors" % player.number
	return ""


## A result of any kind, with some players away and some named in neither list.
func _made_up(party: Party, rng: RandomNumberGenerator, seen: Dictionary[String, int]) -> Result:
	var numbers: Array[int] = []
	for player in party.players:
		if rng.randi_range(0, 7) == 0:
			_count(seen, "unnamed")
		else:
			numbers.append(player.number)
	var kind: Made = rng.randi_range(0, Made.size() - 1) as Made
	_count(seen, "kind %d" % kind)
	var result := Result.new()
	result.kind = RALLY if kind <= Made.RALLY_COMPUTERS else SHAPE
	result.puzzle = "" if result.kind == RALLY else PUZZLES[rng.randi_range(0, PUZZLES.size() - 1)]
	result.finished = rng.randi_range(0, 1) == 0
	if kind == Made.RALLY_COMPUTERS:
		for i in rng.randi_range(1, 4):
			numbers.insert(rng.randi_range(0, numbers.size()), Player.COMPUTER)
	if kind == Made.SHAPE_ALONE:
		result.places.assign(numbers.slice(0, 1))
	elif result.kind == RALLY:
		result.places.assign(numbers)
	else:
		result.teams = Result.Teams.TOGETHER if kind == Made.TOGETHER else Result.Teams.SIDES
		var cut := numbers.size() if kind == Made.TOGETHER else rng.randi_range(0, numbers.size())
		result.sides.append(PackedInt32Array(numbers.slice(0, cut)))
		if kind != Made.TOGETHER:
			result.sides.append(PackedInt32Array(numbers.slice(cut)))
			result.winner = Result.DRAW if kind == Made.DRAW else rng.randi_range(0, 1)
	for number in numbers:
		if number != Player.COMPUTER and rng.randi_range(0, 9) == 0:
			result.away.append(number)
			_count(seen, "away")
	return result
