## Every puzzle of the library as a party's Shape Race on the TV size, with two boards and with one: it plays to its
## results, no step of building ahead takes over 20 ms on this PC, and nothing is left behind after all of them.
extends "res://tests/party_shape_whole_case.gd"

const Loader := preload("res://scripts/shape/shape_loader.gd")
const Ahead := preload("res://scripts/party/screens/shape_page_ahead.gd")
const AheadTimes := preload("res://tests/ahead_times.gd")
const KeptState := preload("res://tests/kept_state.gd")
const ShapePage := preload("res://scripts/party/screens/shape_page.gd")

const MOST_STEP_MS := 20.0
const PUZZLES := 18


## A library of one puzzle, so that the game has no other to pick.
class OneLoader extends Loader:
	var only := ""

	func library_ids() -> Array[String]:
		return [only] as Array[String]


var _one := OneLoader.new()


func test_every_puzzle_with_two_boards() -> void:
	await _every(2, 2)


func test_every_puzzle_with_one_board() -> void:
	await _every(1, 1)


func _every(count: int, boards: int) -> void:
	var ids := Loader.new().library_ids()
	eq(ids.size(), PUZZLES, "the library")
	await open_party(count)
	page.host.party_host.shape.loader = _one
	var nodes := 0
	var orphans := 0.0
	for i in ids.size():
		_one.only = ids[i]
		_one_party(ids[i], boards)
		await tree.process_frame
		await tree.process_frame
		# The first party makes what is kept for the run.
		if i == 0:
			nodes = page.get_child_count()
			orphans = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	eq(page.get_child_count(), nodes, "the shell's pages")
	eq(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), orphans, "orphan nodes")


# From the lobby: the Rally skipped, the Shape Race played to its results, then the party ended.
func _one_party(id: String, boards: int) -> void:
	start_party()
	_one_party_rest(id, boards)


func _one_party_rest(id: String, boards := 2) -> void:
	go(GOAL_PICTURES)
	screen(Asks.What.NEXT)
	screen(Asks.What.SKIP)
	screen(Asks.What.NEXT)
	go(1)
	_time_building(id)
	if party().phase == Party.Phase.TEAMS:
		all_ready()
	to_match()
	eq([game_match().boards[0].puzzle.id, game_match().boards.size()], [id, boards], "the puzzle and its boards")
	go(5)
	check((child("ShapePlace") as ShapePage).ready_for_match(), id + ": on the screen")
	fill(0, game_match().boards[0].lies.size())
	pictures_to(Party.Phase.RESULTS)
	go()
	var entries := party().players[0].entries
	eq(entries[entries.size() - 1].puzzle, id, "the floor shows the puzzle")
	screen(Asks.What.END)
	screen(Asks.What.FRESH)
	eq(party().phase, Party.Phase.LOBBY, "the lobby again")


# A builder of its own over the real host, each of its steps timed.
func _time_building(id: String) -> void:
	var best := await smallest(_step_ms.bind(id, KeptState.new()), MOST_STEP_MS)
	var longest: float = best.max()
	check(longest < MOST_STEP_MS, "%s: step %d of building ahead took %.1f ms" % [id, best.find(longest), longest])


# One go: all built by a new builder from the stores as they were, each step's time in ms (ahead_times.gd).
func _step_ms(id: String, stores: KeptState) -> Array[float]:
	stores.restore()
	var ahead := Ahead.new()
	var took := AheadTimes.of(ahead, page.host, 1, MOST_PICTURES)
	check(ahead.built(), id + ": built")
	ahead.drop()
	return took
