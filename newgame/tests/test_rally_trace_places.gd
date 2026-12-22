## What the ranking and the seed alone settle in every recorded Dart race: the seed, and every car's place in every
## recorded state, ranked from that state's recorded distance, bolts and finish ticks.
extends "res://tests/rally/rally_case.gd"

const RallyTrace := preload("res://tests/rally/rally_trace.gd")
const Ranking := preload("res://scripts/rally/rally_ranking.gd")
const RankInput := preload("res://scripts/rally/rank_input.gd")
const Seed := preload("res://scripts/rally/rally_seed.gd")
const TRACES := 11


func test_every_trace_has_the_seed_of_its_track_and_round() -> void:
	eq(RallyTrace.names().size(), TRACES, "traces found")
	for file in RallyTrace.names():
		var trace := RallyTrace.new(file)
		var race_round: float = trace.setting("round")
		eq(Seed.race_seed(trace.track_id(), int(race_round)), trace.recorded_seed(), file + " seed")


func test_every_recorded_state_has_the_places_of_the_ranking() -> void:
	eq(RallyTrace.names().size(), TRACES, "traces found")
	for file in RallyTrace.names():
		var trace := RallyTrace.new(file)
		var faults: Array[String] = []
		for state: Dictionary in trace.states():
			faults.append_array(_wrong_places(trace, state))
		var first := "none" if faults.is_empty() else faults[0]
		check(faults.is_empty(), "%s: %d wrong places, first %s" % [file, faults.size(), first])


func _wrong_places(trace: RallyTrace, state: Dictionary) -> Array[String]:
	var seats := trace.seats()
	var cars: Array[RankInput] = []
	for slot in seats.size():
		var seat: String = seats[slot]
		var row: Array = state["cars"][slot]
		var distance: float = row[trace.column("distance")]
		var bolts: float = row[trace.column("bolts")]
		var tick := trace.finish_tick(seat)
		if tick > roundi(state["tick"]):
			tick = RankInput.NOT_FINISHED
		cars.append(RankInput.new(seat, slot, distance, int(bolts), tick))
	var got: Dictionary[String, int] = {}
	for place in Ranking.rank_cars(cars):
		got[place.id] = place.place
	var faults: Array[String] = []
	for slot in seats.size():
		var want := roundi(state["cars"][slot][trace.column("place")])
		var have: int = got.get(seats[slot], 0)
		if have != want:
			faults.append("step %d %s: got %d, want %d" % [roundi(state["step"]), seats[slot], have, want])
	return faults
