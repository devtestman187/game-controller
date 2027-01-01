## Every phone's line on the results of a Shape Race between teams or of one team, and its prize line in the moment,
## against a real party host over loopback; and what each of several winners is told, on a party alone.
extends "res://tests/party_phone_case.gd"

const Told := preload("res://scripts/party/party_told.gd")
const SideResult := preload("res://scripts/party/party_side_result.gd")

## The allowed words, by hand from the plan.
const WON := "You won!"
const LOST := "They won"
const DRAWN := "Draw!"
const DID := "You did it!"
## What "place" says of them on the wire: above the 1 that a Shape Race alone says.
const LOST_PLACE := 2
const DRAW_PLACE := 3
const WON_PLACE := 4
const DID_PLACE := 5
## Longer than any test here lasts, so the moment waits for "Go on".
const LONG_MS := 600000


static func _result(sides: Array, winner: int, teams := Result.Teams.SIDES, finished := false) -> SideResult:
	var result := SideResult.new()
	result.kind = Result.Game.SHAPE_RACE
	result.teams = teams
	for side: Array in sides:
		result.sides.append(PackedInt32Array(side))
	result.winner = winner
	result.finished = finished
	result.puzzle = "house"
	return result


## The running game ends with this result.
func _finish(result: Result) -> void:
	var kinds: Array[int] = [Result.Game.SHAPE_RACE]
	hosting.party.kinds = kinds
	check(hosting.party.game_done(result), "the game is done")
	await _heard()


func _to_reward() -> void:
	hosting.party.reward_length_ms = LONG_MS
	hosting.ask(Asks.What.NEXT, hosting.party.turn)
	await _heard()
	eq(hosting.party.phase, Party.Phase.REWARD, "the moment")


## This phone is player 1 and leads; "Leo" is player 2.
func _to_results(result: Result, screen: Array = SCREENS[0]) -> void:
	await _to_game(screen, 5, true)
	await _finish(result)


## The line, the gain and whether a place stands.
func _said() -> Array[String]:
	return [_words("Outcome"), _words("Gain"), _words("Place")]


## Each ending's line, which reads, and in the moment the statue: the winner's own, or the winner's name for the other.
func test_each_ending_has_its_line_on_the_results_and_the_winner_a_statue() -> void:
	var endings: Array = [
		[_result([[1], [2]], 0), WON, "+3"],
		[_result([[2], [1]], 0), LOST, "+1"],
		[_result([[1], [2]], Result.DRAW), DRAWN, "+2"],
		[_result([[1, 2]], Result.DRAW, Result.Teams.TOGETHER, true), DID, "+3"],
		[_result([[1, 2]], Result.DRAW, Result.Teams.TOGETHER, false), "", "+1"],
	]
	for ending: Array in endings:
		await _to_results(ending[0])
		eq(_said(), [ending[1], ending[2], ""] as Array[String], "results: %s" % [ending[1]])
		if [WON, LOST, DID].has(ending[1]):
			await _is_readable(SCREENS[0], "results %s" % [SCREENS[0][0]])
		# On to the moment with the two that have one winner.
		if ending[1] == WON:
			await _to_reward()
			_phone().pages.lot.end_fall()
			eq(_words("RewardWords"), "You won a statue!", "the winner's")
		elif ending[1] == LOST:
			await _to_reward()
			eq(_words("RewardWords"), "Leo won a statue!", "one winner who is not this phone")
		unmount()


func test_somebody_away_is_shown_as_today_with_no_line() -> void:
	var result := _result([[1], [2]], 0)
	result.away = [1]
	await _to_results(result)
	eq(_said(), ["", "+1", ""] as Array[String], "away")


## A party of `count` players in a Shape Race, not over a link.
func _party_of(count: int) -> Party:
	var kinds: Array[int] = [Result.Game.SHAPE_RACE]
	var party := Party.new(kinds, RandomNumberGenerator.new())
	for i in count:
		party.join(i + 1, i + 1)
	party.start()
	past_goal(party)
	party.step(Party.CARD_MS)
	eq(party.phase, Party.Phase.GAME, "the game")
	return party


func _places(party: Party) -> Array[int]:
	var out: Array[int] = []
	for player in party.players:
		out.append(Told.value("place", party, player))
	return out


## Two, three and four winners: each phone hears its own side on the results, and in the moment only a winner is told
## that the statue is theirs (1), as before there were sides.
func test_two_three_and_four_winners_are_each_told() -> void:
	var endings: Array = [
		[_result([[1, 3], [2, 4]], 0), [WON_PLACE, LOST_PLACE, WON_PLACE, LOST_PLACE], [1, 0, 1, 0]],
		[_result([[1], [2, 3, 4]], 1), [LOST_PLACE, WON_PLACE, WON_PLACE, WON_PLACE], [0, 1, 1, 1]],
		[_result([[1, 2], [3, 4]], Result.DRAW), [DRAW_PLACE, DRAW_PLACE, DRAW_PLACE, DRAW_PLACE], [0, 0, 0, 0]],
		[_result([[1, 2, 3, 4]], Result.DRAW, Result.Teams.TOGETHER, true),
			[DID_PLACE, DID_PLACE, DID_PLACE, DID_PLACE], [1, 1, 1, 1]],
		[_result([[1, 2, 3, 4]], Result.DRAW, Result.Teams.TOGETHER), [0, 0, 0, 0], [0, 0, 0, 0]],
	]
	for i in endings.size():
		var party := _party_of(4)
		party.reward_length_ms = LONG_MS
		check(party.game_done(endings[i][0]), "done %d" % i)
		eq(_places(party), Array(endings[i][1], TYPE_INT, "", null), "results %d" % i)
		party.next_step()
		eq(party.phase, Party.Phase.REWARD, "the moment %d" % i)
		eq(_places(party), Array(endings[i][2], TYPE_INT, "", null), "moment %d" % i)


## The first phone's lines are read in the test of the endings.
func test_the_lines_read_on_every_other_phone() -> void:
	for screen: Array in SCREENS.slice(1):
		for result: SideResult in [_result([[1], [2]], 0), _result([[2], [1]], 0),
				_result([[1, 2]], Result.DRAW, Result.Teams.TOGETHER, true)]:
			await _to_results(result, screen)
			await _is_readable(screen, "results %s" % [screen[0]])
			unmount()


func _is_readable(screen: Array, at: String) -> void:
	await _frames()
	var found: Dictionary = Readability.check(shell, Vector2(screen[0]))
	eq(found.faults, [] as Array[String], "readable: " + at)
	var label := _seen("Outcome")
	check(label != null, "the line " + at)
	if label == null:
		return
	var safe: Rect2 = screen[1]
	var box := label.get_global_rect()
	check(safe.grow(0.5).encloses(box), "%s inside the safe area: %s" % [at, box])
	for node_name: String in ["Head", "Gain", "Points", "Next"]:
		var other_thing := _seen(node_name)
		if other_thing != null:
			check(not box.grow(-1.0).intersects(other_thing.get_global_rect()), "%s: the line covers %s" % [at, node_name])
