## Replays what the track alone determines against every recorded Dart race: track id and length, item positions, the
## names of the steering help and inputs, and each car's race distance in every state. Positions, headings, speeds,
## laps, places, bolts, drift, boost, items, events and marks wait for the car, contact, item and race pieces.
extends "res://tests/rally/rally_case.gd"

const RallyTrace := preload("res://tests/rally/rally_trace.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const TOLERANCE := 1e-6
## The recorder writes these eleven races; fewer means a lost trace.
const TRACE_COUNT := 11


func _traces() -> Array[RallyTrace]:
	var out: Array[RallyTrace] = []
	for file in RallyTrace.names():
		out.append(RallyTrace.new(file))
	eq(out.size(), TRACE_COUNT, "traces found")
	return out


func test_every_trace_has_this_track_and_its_length() -> void:
	for trace in _traces():
		var track: RallyTrack = RallyTrack.by_id(trace.track_id())
		check(track != null, "%s: no track %s" % [trace.name, trace.track_id()])
		if track != null:
			near(track.length(), trace.track_length(), TOLERANCE, trace.name + " length")


func test_every_item_sits_where_the_trace_has_it() -> void:
	var track: RallyTrack = RallyTrack.by_id("loop_a")
	for trace in _traces():
		var want := trace.item_positions()
		eq(track.items.size(), want.size(), trace.name + " item count")
		for i in mini(track.items.size(), want.size()):
			var got := track.point_beside(track.items[i].progress, track.items[i].lateral)
			near(got.x, want[i].x, TOLERANCE, "%s item %d x" % [trace.name, i])
			near(got.y, want[i].y, TOLERANCE, "%s item %d y" % [trace.name, i])


func test_every_car_distance_is_its_nearest_progress_plus_whole_laps() -> void:
	var track: RallyTrack = RallyTrack.by_id("loop_a")
	for trace in _traces():
		var rows := 0
		var wrong: Array[String] = []
		for state: Dictionary in trace.states():
			for row: Array in state["cars"]:
				rows += 1
				var fault := _distance_fault(track, trace, state, row)
				if fault != "":
					wrong.append(fault)
		check(rows >= trace.states().size() and rows > 0, "%s: no rows" % trace.name)
		var first := "none" if wrong.is_empty() else wrong[0]
		check(wrong.is_empty(), "%s: %d of %d distances wrong, first %s" % [trace.name, wrong.size(), rows, first])


## Empty when the row's distance fits its position. In the countdown no car has moved, so a car behind the line counts
## as negative; later only the remainder of a lap is fixed by the position.
func _distance_fault(track: RallyTrack, trace: RallyTrace, state: Dictionary, row: Array) -> String:
	var length := track.length()
	var x: float = row[trace.column("x")]
	var y: float = row[trace.column("y")]
	var want: float = row[trace.column("distance")]
	var got := track.nearest_progress(x, y)
	if state["phase"] == "countdown":
		if got > length / 2.0:
			got -= length
	elif length > 0.0:
		got = want + fposmod(got - want + length / 2.0, length) - length / 2.0
	if absf(got - want) <= TOLERANCE:
		return ""
	return "step %d: got %s, want %s" % [int(state["step"]), got, want]


func test_every_steering_help_in_a_trace_has_its_name() -> void:
	var known: Array[String] = []
	for key: String in SteeringHelp.Help.keys():
		known.append(key.to_lower())
	for trace in _traces():
		var help: String = trace.setting("help")
		check(known.has(help), "%s: help %s not in %s" % [trace.name, help, known])


func test_every_input_of_every_step_is_a_steer() -> void:
	for trace in _traces():
		var bad := 0
		for seat: String in trace.seats():
			for step in range(1, trace.steps() + 1):
				if trace.steer(seat, step) < 0:
					bad += 1
		check(trace.steps() > 0, trace.name + ": no steps")
		eq(bad, 0, trace.name + " unknown inputs")


func test_the_reader_turns_an_input_letter_into_a_steer() -> void:
	# solo.json: p1's inputs begin with "R".
	eq(RallyTrace.new("solo.json").steer("p1", 1), Steer.Kind.RIGHT, "solo step 1")
