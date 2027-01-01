## The Rally's moments for the hosts: it reads the race every picture and tells the player of the lines (hosts_talk.gd)
## what happens. It only reads, so a race is the same with and without it. It may be asked any number of times in one
## picture: nothing is told twice. Its time is the race's, which stands still in a pause.
extends RefCounted

const Talk := preload("res://scripts/sound/hosts_talk.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const Cars := preload("res://scripts/race/race_cars.gd")

## A new leader counts once they have led this long, and not before this long after GO.
const LED_S := 0.8
const FIRST_NEWS_S := 5.0
## "Half a second behind" is said from CLOSE_LEAST_S to CLOSE_MOST_S; more than FAR_S ahead is "out in front".
const CLOSE_LEAST_S := 0.3
const CLOSE_MOST_S := 0.7
const FAR_S := 2.0
const FAR_EVERY_S := 20.0
## A new trip into the gravel needs this long out of it: a wheel in and out along the edge is one trip.
const OUT_OF_GRAVEL_S := 1.0
const TRIPS_TOLD := 3
const BUMP_EVERY_S := 15.0
const BESIDE_S := 0.15
const BESIDE_FOR_S := 1.0
const BESIDE_EVERY_S := 20.0
## Behind: the last car gained this many places within this long, in a race of at least this many cars.
const GAINED := 2
const GAINED_IN_S := 6.0
const GAINED_CARS := 3
const LAST_PART := 0.9
const CLOSE_FINISH_S := 0.5
## "It's going to be close" needs this long still to go, and "What a race!" the second car home within this.
const CLOSE_ROOM_S := 0.8
const AFTER_WINNER_S := 1.5
## Nothing lesser is told this long before the leader's last lap and before the line, so that those two are on time.
const LANE_S := 3.0
## A car slower than this is not divided by.
const LEAST_SPEED := 0.5
const NEVER := -1000.0

const TAKES_LEAD := "man-{color}-takes-the-lead"
const OUT_IN_FRONT := "man-{color}-is-out-in-front"
const BUMPS := "man-{color}-bumps-the-wall"
const FROM_BEHIND := "man-{color}-is-coming-from-behind"
const WINS := "man-{color}-wins"
const HALF_BEHIND := "woman-but-look-out-{color}s-only-half-a-second-behind"
const AND_LEADS := "woman-and-{color}-takes-the-lead"
const IN_GRAVEL := "man-oh-no-the-leaders-in-the-gravel"
const THIRD_TRIP := "woman-thats-three-trips-into-the-gravel-so-far"
const BESIDE := "man-theyre-side-by-side"
const CLOSE := "man-its-going-to-be-close"
const LAST_LAP := "woman-this-is-the-last-lap"
const WHAT_A_RACE := "woman-what-a-race"
const COUNT := "man-count-%d"
const GO := "man-go"

var _talk: Talk
var _session: RaceSession
## By car id: its color number.
var _colors: Dictionary[String, int] = {}
## Car ids from first to last, written over each picture.
var _order: Array[String] = []
var _events: Array[RallySimEvent] = []
var _number := 0
var _counting := false
## The leader of this picture and since when, and the one last counted as leader.
var _leader := ""
var _leader_since := 0.0
var _known := ""
var _far := false
var _far_said_s := NEVER
var _bump_said_s := NEVER
var _beside_said_s := NEVER
## By the car behind: since when it is beside the one ahead.
var _beside_since: Dictionary[String, float] = {}
## By car: when it was last the last one, when it was last in the gravel, and its trips there.
var _last_at: Dictionary[String, float] = {}
var _gravel_at: Dictionary[String, float] = {}
var _trips: Dictionary[String, int] = {}
var _third_said := false
var _lap_said := false
var _close_said := false
var _won := false


func _init(talk: Talk) -> void:
	_talk = talk


## The names of all the Rally's recordings.
static func slugs() -> Array[String]:
	var out: Array[String] = [IN_GRAVEL, THIRD_TRIP, BESIDE, CLOSE, LAST_LAP, WHAT_A_RACE, GO]
	for number in range(1, 4):
		out.append(COUNT % number)
	for color in Line.COLOR_WORDS.size():
		for words: String in [TAKES_LEAD, OUT_IN_FRONT, BUMPS, FROM_BEHIND, WINS, HALF_BEHIND, AND_LEADS]:
			out.append(Line.new(words, color).slug())
	return out


func hear(events: Array[RallySimEvent]) -> void:
	_events.append_array(events)


## No race is on the screen: what is still being said of it stops.
func leave() -> void:
	_events.clear()
	if _session != null:
		_session = null
		_talk.forget()


## One picture. `resume_left_ms`: what is left of the count that holds the race after a pause. The moments are told from
## the least to the most important, so that the last one told is the one that waits.
func picture(session: RaceSession, resume_left_ms: int) -> void:
	if session != _session:
		_take_up(session)
	_follow_count(resume_left_ms)
	if session.countdown_left_s() <= 0.0 and resume_left_ms <= 0:
		_follow_race()
	_events.clear()


func _take_up(session: RaceSession) -> void:
	_talk.new_game()
	_session = session
	var ids: Array[String] = []
	ids.assign(session.sim.cars.keys())
	_colors.clear()
	for look in Cars.looks_for(ids, session.players):
		_colors[look.id] = look.color
	_order.assign(ids)
	for memory: Dictionary in [_beside_since, _last_at, _gravel_at, _trips]:
		memory.clear()
	_number = 0
	_counting = false
	_leader = ""
	_known = ""
	_far = false
	_far_said_s = NEVER
	_bump_said_s = NEVER
	_beside_said_s = NEVER
	_third_said = false
	_lap_said = false
	_close_said = false
	# A race come upon with a car already home has had its winner.
	_won = not session.sim.finish_ticks.is_empty()


# The numbers the page shows, and "Go!" as the start count ends. After a pause the count starts again, and so here.
func _follow_count(resume_left_ms: int) -> void:
	if _talk.is_held():
		_number = 0
		return
	var left_s := _session.countdown_left_s()
	var number := ceili(left_s) if left_s > 0.0 else ceili(resume_left_ms / 1000.0)
	if left_s > 0.0:
		_counting = true
	elif _counting:
		_counting = false
		_talk.say(Moment.new(Line.new(GO), Moment.Rank.MUST))
	if number != _number:
		_number = number
		if number > 0:
			_talk.say(Moment.new(Line.new(COUNT % number), Moment.Rank.MUST))


func _rank_now() -> void:
	for id: String in _colors:
		_order[_session.step_place_of(id) - 1] = id


func _follow_race() -> void:
	_rank_now()
	if not _won and not _session.sim.finish_ticks.is_empty():
		_won = true
		_tell_winner()
	if _session.race_over():
		return
	var lane := _in_the_lane()
	_follow_beside(lane)
	_follow_behind(lane)
	_follow_bumps(lane)
	_follow_gravel(lane)
	_follow_leader(lane)
	_follow_end()


func _now() -> float:
	return _session.sim.race_time_s


func _car(id: String) -> RallyCar:
	return _session.sim.cars[id]


func _distance(id: String) -> float:
	return _car(id).race_distance(_session.sim.track)


func _line(words: String, id: String) -> Line:
	return Line.new(words, _colors[id])


# The time behind first of the second car, below 0 while it is not known.
func _second_gap_s() -> float:
	return _session.times_of(_order[1]).gap_s


func _seconds_to(tiles: float) -> float:
	return (tiles - _distance(_order[0])) / maxf(_car(_order[0]).speed, LEAST_SPEED)


# Just before the leader's last lap begins, and just before the line.
func _in_the_lane() -> bool:
	var lap := _session.sim.track.length()
	var laps := _session.sim.settings.laps
	for at: int in [laps - 1, laps]:
		var left_s := _seconds_to(at * lap)
		if at > 0 and left_s > 0.0 and left_s <= LANE_S:
			return true
	return false


func _follow_beside(lane: bool) -> void:
	for i in range(1, _order.size()):
		var behind := _order[i]
		if not _beside(i):
			_beside_since.erase(behind)
			continue
		var since: float = _beside_since.get_or_add(behind, _now())
		if lane or _now() - since < BESIDE_FOR_S or _now() - _beside_said_s < BESIDE_EVERY_S:
			continue
		var moment := Moment.new(Line.new(BESIDE))
		moment.still = func() -> bool: return _order.find(behind) > 0 and _beside(_order.find(behind))
		moment.said = func() -> void: _beside_said_s = _now()
		_talk.say(moment)


# Whether the car in that place (from 0) is beside the one ahead of it.
func _beside(place: int) -> bool:
	var behind := _car(_order[place])
	if behind.finished or _car(_order[place - 1]).finished:
		return false
	var apart := absf(_distance(_order[place - 1]) - _distance(_order[place]))
	return apart / maxf(behind.speed, LEAST_SPEED) <= BESIDE_S


func _follow_behind(lane: bool) -> void:
	var cars := _order.size()
	if cars < GAINED_CARS:
		return
	for i in cars:
		var id := _order[i]
		if i == cars - 1:
			_last_at[id] = _now()
		elif i <= cars - 1 - GAINED and _now() - _last_at.get(id, NEVER) <= GAINED_IN_S:
			_last_at.erase(id)
			if not lane and not _car(id).finished:
				var moment := Moment.new(_line(FROM_BEHIND, id))
				moment.still = func() -> bool: return _order.find(id) <= cars - 1 - GAINED
				_talk.say(moment)


func _follow_bumps(lane: bool) -> void:
	for event in _events:
		if event.kind != RallyCar.Event.WALL_BUMP or lane or _now() - _bump_said_s < BUMP_EVERY_S:
			continue
		var moment := Moment.new(_line(BUMPS, event.id))
		moment.said = func() -> void: _bump_said_s = _now()
		_talk.say(moment)


func _follow_gravel(lane: bool) -> void:
	for id: String in _colors:
		var car := _car(id)
		if car.finished or car.airborne() or not car.edges.on_grass():
			continue
		var new_trip: bool = _now() - _gravel_at.get(id, NEVER) >= OUT_OF_GRAVEL_S
		_gravel_at[id] = _now()
		if not new_trip:
			continue
		_trips[id] = _trips.get(id, 0) + 1
		if lane:
			continue
		if _trips[id] == TRIPS_TOLD and not _third_said:
			var third := Moment.new(Line.new(THIRD_TRIP), Moment.Rank.NEWS)
			third.said = func() -> void: _third_said = true
			_talk.say(third)
		# The leader of the picture before: the gravel may have cost the place already.
		if id == _leader:
			_tell_leader_in_gravel(id)


func _tell_leader_in_gravel(id: String) -> void:
	var moment := Moment.new(Line.new(IN_GRAVEL), Moment.Rank.NEWS)
	moment.reply = func() -> Line:
		_rank_now()
		if _order[0] == id:
			return null
		_known = _order[0]
		return _line(AND_LEADS, _order[0])
	_talk.say(moment)


func _follow_leader(lane: bool) -> void:
	var leader := _order[0]
	if _known == "":
		_known = leader
	if leader != _leader:
		_leader = leader
		_leader_since = _now()
		_far = false
	if _now() - _leader_since < LED_S or _car(leader).finished:
		return
	var early := _now() < FIRST_NEWS_S
	var far := _second_gap_s() > FAR_S
	if leader != _known:
		_known = leader
		if not early and not lane and not far:
			_tell_new_leader(leader)
	if not far:
		_far = false
	elif not _far and not early:
		_far = true
		if not lane and _now() - _far_said_s >= FAR_EVERY_S:
			var moment := Moment.new(_line(OUT_IN_FRONT, leader), Moment.Rank.NEWS)
			moment.still = func() -> bool: return _order[0] == leader
			moment.said = func() -> void: _far_said_s = _now()
			_talk.say(moment)


func _tell_new_leader(leader: String) -> void:
	var second := _order[1]
	var moment := Moment.new(_line(TAKES_LEAD, leader), Moment.Rank.NEWS)
	moment.still = func() -> bool: return _order[0] == leader
	moment.reply = func() -> Line:
		_rank_now()
		var gap_s := _second_gap_s()
		var close := gap_s >= CLOSE_LEAST_S and gap_s <= CLOSE_MOST_S
		return _line(HALF_BEHIND, second) if close and _order[0] == leader and _order[1] == second else null
	_talk.say(moment)


# The leader's last lap: as it begins, and a close finish on its last part.
func _follow_end() -> void:
	var laps := _session.sim.settings.laps
	var car := _car(_order[0])
	if car.finished or car.laps_completed != laps - 1:
		return
	var lap := _session.sim.track.length()
	var gap_s := _second_gap_s()
	if not _close_said and _distance(_order[0]) >= (laps - 1 + LAST_PART) * lap and gap_s >= 0.0 \
			and gap_s <= CLOSE_FINISH_S and _seconds_to(laps * lap) >= CLOSE_ROOM_S:
		_close_said = true
		_talk.say(Moment.new(Line.new(CLOSE), Moment.Rank.CLOSE))
	# A race of one lap is on its last from the start: nothing to tell.
	if not _lap_said and laps > 1:
		_lap_said = true
		var moment := Moment.new(Line.new(LAST_LAP), Moment.Rank.MUST)
		moment.late_s = Moment.ENDING_LATE_S
		_talk.say(moment)


func _tell_winner() -> void:
	var winner := _order[0]
	var moment := Moment.new(_line(WINS, winner), Moment.Rank.WIN)
	moment.late_s = Moment.ENDING_LATE_S
	moment.reply = func() -> Line:
		var times := _session.sim.finish_times_s
		var second := _order[1]
		var close: bool = times.has(second) and times[second] - times[winner] <= AFTER_WINNER_S
		return Line.new(WHAT_A_RACE) if close else null
	_talk.say(moment)
