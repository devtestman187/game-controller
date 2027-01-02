## The Rally's numbers per human player: the events the rules report (rally_events) and the cars at each picture (step,
## read_session). Computer cars have no entry. What is counted, and from where:
## drift1, drift2: DRIFT_TIER_1 and DRIFT_TIER_2 events (a drift that reached that level, once each).
## driftBoosts: RELEASE_BOOST events (a boost granted when a drift with a level ends).
## wallHits: WALL_BUMP events (each push off a wall; a car that scrapes on is pushed each step it is hit).
## pads: PAD_BOOST events (each speed pad entered); the key is left out when the track has no pads.
## jumps: TAKEOFF events (each jump started; landings are not counted); left out unless ramps are on in this race.
## hitsGiven, hitsTaken: BUMP events; the bumper (event id) gives, the bumped (other_id) takes.
## place, laps, bolts: the place (asked every 0.1 s of racing, and as the race ends), the laps done and the bolts held;
## kept after a skip.
## lapS: each finished lap's time (the session's times_of); a new one is seen by the time its lap began.
## gravelTrips, gravelS: the car's edges say it is on the grass (loop_b's gravel); a trip is each time it gets there, the
## seconds are the race's time up to each picture that finds it there. Left out on a track with no edges.
## puddles, cones: an item the car's item state newly holds as driven into (puddles) or taken (cones), also when a
## shield took the hit. shields: the car's shield was there and is gone. Each left out when the race has none.
## standInS: the race's time in which the computer drove for the player (car.stand_in).
## The round: leads, changes of first place among all cars after the first second, each held 0.5 s; gapS, the seconds
## between the first and second player over the line, left out when fewer than two came.
## newDrift: 1 for a race with the "New" drift, which a host can change between two races of a party.
## Gravel, items and stand-in stop counting when the car has finished.
extends "res://scripts/stats/round_count.gd"

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyCarItems := preload("res://scripts/rally/rally_car_items.gd")
const RallyItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const CarTimes := preload("res://scripts/rally/rally_car_times.gd")

## Changes of first place count from this time of racing on, and once the new leader has held it this long.
const LEADS_FROM_S := 1.0
const LEAD_HELD_S := 0.5
## Float slack for a time meant to be exactly the hold.
const SLACK_S := 1e-9
## Places are asked this often in racing time, not in every picture: ranking the cars is most of a picture's counting.
const RANK_S := 0.1


## One player's car of this session, and what was seen of it at the last picture. Held so that a picture looks nothing up.
class Seen extends RefCounted:
	var car: RallyCar
	var items: RallyCarItems
	var times: CarTimes
	var values: Dictionary
	var lap_began_s := 0.0
	var on_gravel := false
	var shield := false
	## One bit for each puddle and cone of the race, in their list's order.
	var puddles := 0
	var cones := 0


## The car each player's number drives in the race that is on, by number; "" for none.
var _car_of: Dictionary[int, String] = {}
var _numbers := PackedInt32Array()
## The players who have a car in this session.
var _seen: Array[Seen] = []
## The session the features were read from, and what its track and race have.
var _session_seen: RaceSession = null
var _pads := false
var _jumps := false
var _gravel := false
var _shields := false
## The item indexes of the puddles and cones that are on the track in this race.
var _puddle_at: Array[int] = []
var _cone_at: Array[int] = []
var _race_s := 0.0
## The racing time the places were last asked at.
var _ranked_s := -INF
## The car first in place, and a car that is first now but not for long enough yet.
var _leader := ""
var _next_leader := ""
var _next_since_s := 0.0


## Once: every player's numbers start at zero, and only the events that any race has are counted from the start.
func begin(_host: PartyHost, numbers: PackedInt32Array) -> void:
	_numbers = numbers
	for number in numbers:
		_car_of[number] = ""
		each[number] = {"drift1": 0, "drift2": 0, "driftBoosts": 0, "wallHits": 0, "hitsGiven": 0, "hitsTaken": 0}


## Sets the car that a player's number drives ("" for none).
func seat(number: int, car_id: String) -> void:
	_car_of[number] = car_id


## Every picture: what the cars of the race that is on say. Its seats are taken as it is first seen.
func step(host: PartyHost, _delta_ms: int) -> void:
	var race := host.race
	if race == null or race.session == null:
		return
	if race.session != _session_seen:
		for number in _numbers:
			seat(number, race.car_of(number))
	read_session(race.session)


## Each seated player's car as it is now, the features this race has, the lead and the gap.
func read_session(session: RaceSession) -> void:
	if session != _session_seen:
		_start_session(session)
	var sim := session.sim
	var passed_s := sim.race_time_s - _race_s
	_race_s = sim.race_time_s
	# A race that is over is ranked at once, so the last values kept are the finishing ones.
	var rank := _race_s - _ranked_s >= RANK_S - SLACK_S or sim.race_over()
	for seen in _seen:
		var car := seen.car
		if rank:
			seen.values["place"] = session.step_place_of(car.id)
			seen.values["laps"] = car.laps_completed
			seen.values["bolts"] = car.bolts
		if seen.times.lap_began_s > seen.lap_began_s:
			_add_lap(seen)
		if not car.finished:
			_read_car(seen, car, passed_s)
	if rank:
		_ranked_s = _race_s
		_read_lead(session)
	if sim.finish_times_s.size() > 1:
		_read_gap(session)


## What the rules report in one picture's steps of the Rally.
func rally_events(events: Array[RallySimEvent]) -> void:
	for event in events:
		if event.kind == RallyCar.Event.BUMP:
			_add(event.id, "hitsGiven")
			_add(event.other_id, "hitsTaken")
		else:
			_add(event.id, _key_of(event.kind))


## A race that is still there is read once more: the last car crosses the line in the picture that ends the round.
func finish(host: PartyHost) -> void:
	if host != null and host.race != null and host.race.session != null and host.race.session == _session_seen:
		read_session(host.race.session)
	for number in _numbers:
		var values: Dictionary = each[number]
		for key: String in ["gravelS", "standInS"]:
			if values.has(key):
				values[key] = snappedf(values[key], 0.01)


func _start_session(session: RaceSession) -> void:
	_session_seen = session
	_features(session)
	_race_s = session.sim.race_time_s
	_ranked_s = -INF
	_leader = ""
	_next_leader = ""
	_seen.clear()
	for number in _numbers:
		var id: String = _car_of[number]
		if id != "" and session.sim.cars.has(id):
			_seen.append(_seen_of(session, id, each[number]))
	round_values["newDrift"] = int(session.sim.settings.new_drift)
	if not round_values.has("leads"):
		round_values["leads"] = 0


func _seen_of(session: RaceSession, id: String, values: Dictionary) -> Seen:
	var seen := Seen.new()
	seen.car = session.sim.cars[id]
	seen.items = session.sim.car_items[id]
	seen.times = session.times_of(id)
	seen.values = values
	if not values.has("lapS"):
		_add_keys(values)
	return seen


func _features(session: RaceSession) -> void:
	var sim := session.sim
	_pads = false
	_shields = false
	_puddle_at.clear()
	_cone_at.clear()
	for i in sim.track.items.size():
		if not sim.world.is_present(i):
			continue
		match sim.track.items[i].kind:
			RallyItemSpec.Kind.PAD:
				_pads = true
			RallyItemSpec.Kind.SHIELD:
				_shields = true
			RallyItemSpec.Kind.PUDDLE:
				_puddle_at.append(i)
			RallyItemSpec.Kind.CONE:
				_cone_at.append(i)
	_jumps = sim.settings.ramps and not sim.track.ramps.is_empty()
	_gravel = sim.track.edges != null


# The keys of this race that the player's numbers do not hold yet.
func _add_keys(values: Dictionary) -> void:
	values["lapS"] = []
	values["standInS"] = 0.0
	if _pads:
		values["pads"] = 0
	if _jumps:
		values["jumps"] = 0
	if _gravel:
		values["gravelTrips"] = 0
		values["gravelS"] = 0.0
	if _shields:
		values["shields"] = 0
	if not _puddle_at.is_empty():
		values["puddles"] = 0
	if not _cone_at.is_empty():
		values["cones"] = 0


func _add_lap(seen: Seen) -> void:
	seen.lap_began_s = seen.times.lap_began_s
	var laps: Array = seen.values["lapS"]
	laps.append(snappedf(seen.times.last_s, 0.01))


# The gravel, the stand-in, the shield and the items of one car; `passed_s` is the race's time since the last picture.
# The item lists are the car's own, read as they are: asking for the sorted one would make a copy.
func _read_car(seen: Seen, car: RallyCar, passed_s: float) -> void:
	var values := seen.values
	if car.stand_in:
		values["standInS"] += passed_s
	if _gravel:
		var on := car.edges.grass_side != 0.0
		if on:
			values["gravelS"] += passed_s
			if not seen.on_gravel:
				values["gravelTrips"] += 1
		seen.on_gravel = on
	if _shields:
		if seen.shield and not car.has_shield:
			values["shields"] += 1
		seen.shield = car.has_shield
	if not _puddle_at.is_empty():
		seen.puddles = _count_new(values, "puddles", _puddle_at, seen.items._inside, seen.puddles)
	if not _cone_at.is_empty():
		seen.cones = _count_new(values, "cones", _cone_at, seen.items._taken, seen.cones)


# One more of `key` for each item of `at` that is in `held` and was not; returns the bits of those in it now.
static func _count_new(values: Dictionary, key: String, at: Array[int], held: Array[int], before: int) -> int:
	var now := 0
	for i in at.size():
		if held.has(at[i]):
			now |= 1 << i
			if before & (1 << i) == 0:
				values[key] += 1
	return now


func _read_lead(session: RaceSession) -> void:
	if _leader != "" and session.step_place_of(_leader) == 1:
		_next_leader = ""
		return
	var first := ""
	for id: String in session.sim.cars:
		if session.step_place_of(id) == 1:
			first = id
			break
	var time_s := session.sim.race_time_s
	if _leader == "" or time_s < LEADS_FROM_S:
		_leader = first
		_next_leader = ""
	elif first != _next_leader:
		_next_leader = first
		_next_since_s = time_s
	elif time_s - _next_since_s >= LEAD_HELD_S - SLACK_S:
		_leader = first
		_next_leader = ""
		round_values["leads"] += 1


func _read_gap(session: RaceSession) -> void:
	var first := INF
	var second := INF
	for number in _numbers:
		var at: float = session.sim.finish_times_s.get(_car_of[number], INF)
		if at < first:
			second = first
			first = at
		elif at < second:
			second = at
	if second < INF:
		round_values["gapS"] = snappedf(second - first, 0.01)


## One more of a key for the player whose car has this id; a key that is not there (a feature not in the race) stays so.
func _add(car_id: String, key: String) -> void:
	if key == "" or car_id == "":
		return
	for number in _numbers:
		if _car_of[number] == car_id:
			var values: Dictionary = each[number]
			if values.has(key):
				values[key] = int(values[key]) + 1
			return


static func _key_of(kind: RallyCar.Event) -> String:
	match kind:
		RallyCar.Event.DRIFT_TIER_1:
			return "drift1"
		RallyCar.Event.DRIFT_TIER_2:
			return "drift2"
		RallyCar.Event.RELEASE_BOOST:
			return "driftBoosts"
		RallyCar.Event.WALL_BUMP:
			return "wallHits"
		RallyCar.Event.PAD_BOOST:
			return "pads"
		RallyCar.Event.TAKEOFF:
			return "jumps"
	return ""
