## The Rally's numbers per human player: the events the rules report (rally_events) and the cars at each picture (step,
## read_session). Computer cars have no entry. What is counted, and from where:
## drift1, drift2: DRIFT_TIER_1 and DRIFT_TIER_2 events (a drift that reached that level, once each).
## driftBoosts: RELEASE_BOOST events (a boost granted when a drift with a level ends).
## wallHits: WALL_BUMP events (each push off a wall; a car that scrapes on is pushed each step it is hit).
## pads: PAD_BOOST events (each speed pad entered); the key is left out when the track has no pads.
## jumps: TAKEOFF events (each jump started; landings are not counted); left out unless ramps are on in this race.
## hitsGiven, hitsTaken: BUMP events; the bumper (event id) gives, the bumped (other_id) takes.
## place, laps, bolts: the place after the last step, the laps done and the bolts held; kept after a skip.
extends "res://scripts/stats/round_count.gd"

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")

## The car each player's number drives in the race that is on, by number; "" for none.
var _car_of: Dictionary[int, String] = {}
var _numbers := PackedInt32Array()
## The session the features were read from, and whether its track has pads and its race jumps.
var _session_seen: RaceSession = null
var _pads := false
var _jumps := false


## Once: every player's numbers start at zero, and only the events that any race has are counted from the start.
func begin(_host: PartyHost, numbers: PackedInt32Array) -> void:
	_numbers = numbers
	for number in numbers:
		_car_of[number] = ""
		each[number] = {"drift1": 0, "drift2": 0, "driftBoosts": 0, "wallHits": 0, "hitsGiven": 0, "hitsTaken": 0}


## Sets the car that a player's number drives ("" for none).
func seat(number: int, car_id: String) -> void:
	_car_of[number] = car_id


## Every picture: the seats of the race that is on, then its place, laps and bolts.
func step(host: PartyHost, _delta_ms: int) -> void:
	var race := host.race
	if race == null:
		return
	for number in _numbers:
		seat(number, race.car_of(number))
	if race.session != null:
		read_session(race.session)


## The place, laps and bolts of each seated player's car, and the features this race has (pads, jumps with ramps on).
func read_session(session: RaceSession) -> void:
	if session != _session_seen:
		_session_seen = session
		_features(session)
	var sim := session.sim
	for number in _numbers:
		var id: String = _car_of[number]
		var car: RallyCar = sim.cars.get(id)
		if id == "" or car == null:
			continue
		var values: Dictionary = each[number]
		values["place"] = session.step_place_of(id)
		values["laps"] = car.laps_completed
		values["bolts"] = car.bolts
		if _pads and not values.has("pads"):
			values["pads"] = 0
		if _jumps and not values.has("jumps"):
			values["jumps"] = 0


## What the rules report in one picture's steps of the Rally.
func rally_events(events: Array[RallySimEvent]) -> void:
	for event in events:
		if event.kind == RallyCar.Event.BUMP:
			_add(event.id, "hitsGiven")
			_add(event.other_id, "hitsTaken")
		else:
			_add(event.id, _key_of(event.kind))


func finish(_host: PartyHost) -> void:
	pass


func _features(session: RaceSession) -> void:
	_pads = false
	for item in session.sim.track.items:
		if item.kind == RallyItemSpec.Kind.PAD:
			_pads = true
	_jumps = session.sim.settings.ramps and not session.sim.track.ramps.is_empty()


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
