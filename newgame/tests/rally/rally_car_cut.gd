## How far into a recorded race a car can be replayed with the car rules alone. Worked out from the trace only (marks,
## events and recorded states), never from where the replayed car differs. Three things not yet ported can touch a car,
## and the replay of that car ends before the first of them:
## 1. an item or the rabbit: the step before the car's first item mark or padBoost event;
## 2. contact: recorded states may be 10 steps apart, so each pair of cars is joined by straight lines between two
##    states; if they come within the touching distance plus a margin, both end at the earlier state;
## 3. catch-up (the place logic): a car recorded in the back half at either of two states, and drifting at the later one
##    or with a catchUp mark between them, ends at the earlier state.
extends RefCounted

const RallyTrace := preload("res://tests/rally/rally_trace.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")

const ITEM_MARKS: Array[String] = ["bolt", "shield", "shieldPop", "cone", "puddle", "rabbit"]
## Over 10 steps a turning car strays up to about this far from the straight line between its two recorded places.
const CONTACT_MARGIN_TILES := 0.1


## The last step to compare, for each seat in seat order.
static func last_steps(trace: RallyTrace) -> Array[int]:
	var out: Array[int] = []
	for seat: String in trace.seats():
		out.append(mini(_before_items(trace, seat), mini(_before_contact(trace, out.size()),
				_before_catch_up(trace, out.size()))))
	return out


static func _before_items(trace: RallyTrace, seat: String) -> int:
	var last := trace.steps()
	for mark: Array in trace.marks():
		if mark[1] == seat and ITEM_MARKS.has(mark[2]):
			last = mini(last, roundi(mark[0]) - 1)
	for event: Array in trace.events():
		if event[1] == seat and event[2] == "padBoost":
			last = mini(last, roundi(event[0]) - 1)
	return last


static func _before_contact(trace: RallyTrace, index: int) -> int:
	var car_size: float = trace.setting("carSize")
	var reach := 2.0 * Rules.CAR_RADIUS_TILES * car_size + CONTACT_MARGIN_TILES
	var states := trace.states()
	for s in range(1, states.size()):
		var before: Array = states[s - 1]["cars"]
		var after: Array = states[s]["cars"]
		for other in before.size():
			if other != index and _gap(trace, [before[index], before[other]], [after[index], after[other]]) < reach:
				return roundi(states[s - 1]["step"])
	return trace.steps()


## The closest two cars come when each moves straight from its row in `before` to its row in `after`.
static func _gap(trace: RallyTrace, before: Array, after: Array) -> float:
	var x := trace.column("x")
	var y := trace.column("y")
	var x0: float = before[1][x] - before[0][x]
	var y0: float = before[1][y] - before[0][y]
	var dx: float = after[1][x] - after[0][x] - x0
	var dy: float = after[1][y] - after[0][y] - y0
	var moved := dx * dx + dy * dy
	var t := clampf(-(x0 * dx + y0 * dy) / moved, 0.0, 1.0) if moved > 0.0 else 0.0
	return sqrt((x0 + dx * t) ** 2 + (y0 + dy * t) ** 2)


static func _before_catch_up(trace: RallyTrace, index: int) -> int:
	var seat: String = trace.seats()[index]
	var front := (trace.seats().size() + 1) >> 1
	var states := trace.states()
	for s in range(1, states.size()):
		var before: Array = states[s - 1]["cars"][index]
		var after: Array = states[s]["cars"][index]
		var place := trace.column("place")
		if before[place] <= front and after[place] <= front:
			continue
		var from := roundi(states[s - 1]["step"])
		var to := roundi(states[s]["step"])
		if after[trace.column("driftDir")] != 0 or _caught_up(trace, seat, from, to):
			return from
	return trace.steps()


static func _caught_up(trace: RallyTrace, seat: String, from: int, to: int) -> bool:
	for mark: Array in trace.marks():
		if mark[1] == seat and mark[2] == "catchUp" and mark[0] > from and mark[0] <= to:
			return true
	return false
