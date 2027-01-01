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
const Words := preload("res://scripts/party/screens/hosts_rally_words.gd")
const Said := preload("res://scripts/party/screens/hosts_rally_said.gd")
const View := preload("res://scripts/party/screens/hosts_rally_view.gd")
const Lead := preload("res://scripts/party/screens/hosts_rally_lead.gd")
const Near := preload("res://scripts/party/screens/hosts_rally_near.gd")
const Gravel := preload("res://scripts/party/screens/hosts_rally_gravel.gd")

const BUMP_EVERY_S := 10.0
## The part of the last lap from which a close finish is told.
const LAST_PART := 0.8
const CLOSE_FINISH_S := 0.5
## "It's going to be close" needs this long still to go, and "What a race!" the second car home within this.
const CLOSE_ROOM_S := 0.8
const AFTER_WINNER_S := 1.5
## The last lap found the talk busy: it is told again this long after the lap began.
const LAP_WAITS_S := 5.0
## Nothing lesser is told this long before the leader's last lap and before the line, so that those two are on time.
const LANE_S := 3.0
## Every third picture at 60 a second: too short a wait to be heard in what they say, and a TV has no time to spare.
const LOOK_EVERY_S := 0.045

var _talk: Talk
var _said: Said
## The race listened to, and what is said of its leader, of cars close together and of the gravel; made anew for each
## race, and all null while there is none.
var _view: View
var _lead: Lead
var _near: Near
var _gravel: Gravel
var _events: Array[RallySimEvent] = []
## The race's time when it was last looked at.
var _followed_s := Said.NEVER
var _number := 0
var _counting := false
var _bump_said_s := Said.NEVER
var _lap_said := false
## "This is the last lap", kept to be told again until it is said, and until when.
var _lap: Moment
var _lap_until_s := Said.NEVER
## "It's going to be close", kept to be told again until it is said.
var _close: Moment
var _close_said := false
var _won := false


func _init(talk: Talk) -> void:
	_talk = talk
	_said = Said.new(talk)
	_talk.started.connect(_note_said)


## The names of all the Rally's recordings.
static func slugs() -> Array[String]:
	return Words.slugs()


func hear(events: Array[RallySimEvent]) -> void:
	_events.append_array(events)


## No race is on the screen: what is still being said of it stops.
func leave() -> void:
	_events.clear()
	if _view != null:
		_let_go()
		_talk.forget()


# The race and what is remembered of it, so that neither is kept for the rest of the party.
func _let_go() -> void:
	if _view == null:
		return
	_lead.drop()
	_near.drop()
	_gravel.drop()
	_view = null
	_lead = null
	_near = null
	_gravel = null


## One picture. `resume_left_ms`: what is left of the count that holds the race after a pause. The moments are told from
## the least to the most important, so that the last one told is the one that waits.
func picture(session: RaceSession, resume_left_ms: int) -> void:
	if _view == null or session != _view.session:
		_take_up(session)
	_follow_count(resume_left_ms)
	if session.countdown_left_s() <= 0.0 and resume_left_ms <= 0 and _is_due():
		_followed_s = _view.now()
		_follow_race()
	_events.clear()


# What happened is told in its own picture; who is where is looked at only so often.
func _is_due() -> bool:
	var since_s := _view.now() - _followed_s
	return since_s <= 0.0 or since_s >= LOOK_EVERY_S or not _events.is_empty() \
			or (not _won and not _view.session.sim.finish_ticks.is_empty())


func _note_said(slug: String) -> void:
	if _view != null:
		_said.note(slug, _view.now())


func _take_up(session: RaceSession) -> void:
	_let_go()
	_talk.new_game()
	_view = View.new(session)
	_said.start_over(_view.now())
	_lead = Lead.new(_view, _said)
	_near = Near.new(_view, _said)
	_gravel = Gravel.new(_view, _said, _lead)
	_followed_s = Said.NEVER
	_number = 0
	_counting = false
	_bump_said_s = Said.NEVER
	_lap_said = false
	_lap = null
	_close = null
	_close_said = false
	# A race come upon with a car already home has had its winner.
	_won = not session.sim.finish_ticks.is_empty()


# The numbers the page shows, and "Go!" as the start count ends. After a pause the count starts again, and so here.
func _follow_count(resume_left_ms: int) -> void:
	if _talk.is_held():
		_number = 0
		return
	var left_s := _view.session.countdown_left_s()
	var number := ceili(left_s) if left_s > 0.0 else ceili(resume_left_ms / 1000.0)
	if left_s > 0.0:
		_counting = true
	elif _counting:
		_counting = false
		_talk.say(Moment.new(Line.new(Words.GO), Moment.Rank.MUST))
	if number != _number:
		_number = number
		if number > 0:
			_talk.say(Moment.new(Line.new(Words.COUNT % number), Moment.Rank.MUST))


func _follow_race() -> void:
	_view.rank()
	if not _won and not _view.session.sim.finish_ticks.is_empty():
		_won = true
		_tell_winner()
	if _view.session.race_over():
		# The ending's podium stands now: only the winner's line, begun or waiting, still belongs to the race.
		_talk.drop_waiting(Moment.Rank.WIN)
		return
	var lane := _in_the_lane()
	_near.follow(lane)
	_follow_bumps(lane)
	_gravel.follow(lane)
	_lead.follow(lane)
	_follow_end()


# Just before the leader's last lap begins, and just before the line.
func _in_the_lane() -> bool:
	var lap := _view.session.sim.track.length()
	var laps := _view.session.sim.settings.laps
	return (laps > 1 and _is_near((laps - 1) * lap)) or _is_near(laps * lap)


func _is_near(tiles: float) -> bool:
	var left_s := _view.seconds_to(tiles)
	return left_s > 0.0 and left_s <= LANE_S


func _follow_bumps(lane: bool) -> void:
	for event in _events:
		if event.kind != RallyCar.Event.WALL_BUMP or lane or _view.now() - _bump_said_s < BUMP_EVERY_S \
				or not _said.room_for_small(_view.now()):
			continue
		var moment := Moment.new(_view.line(Words.BUMPS, event.id))
		moment.said = func() -> void: _bump_said_s = _view.now()
		_said.tell(moment, _view.now())


# The leader's last lap: as it begins, and a close finish on its last part.
func _follow_end() -> void:
	var laps := _view.session.sim.settings.laps
	var car := _view.car(_view.order[0])
	if car.finished or car.laps_completed != laps - 1:
		return
	var lap := _view.session.sim.track.length()
	if not _close_said and _view.distance(_view.order[0]) >= (laps - 1 + LAST_PART) * lap and _close_gap() \
			and _view.seconds_to(laps * lap) >= CLOSE_ROOM_S:
		if _close == null:
			_close = Moment.new(Line.new(Words.CLOSE), Moment.Rank.CLOSE)
			_close.still = _close_gap
			_close.said = func() -> void: _close_said = true
		_talk.say(_close)
	# A race of one lap is on its last from the start: nothing to tell.
	if laps > 1:
		_follow_last_lap()


func _close_gap() -> bool:
	var gap_s := _view.second_gap_s()
	return gap_s >= 0.0 and gap_s <= CLOSE_FINISH_S


func _follow_last_lap() -> void:
	if _lap == null:
		_lap = Moment.new(Line.new(Words.LAST_LAP), Moment.Rank.MUST)
		_lap.late_s = Moment.ENDING_LATE_S
		_lap.said = func() -> void: _lap_said = true
		_lap_until_s = _view.now() + LAP_WAITS_S
	if not _lap_said and _view.now() <= _lap_until_s:
		_talk.say(_lap)


func _tell_winner() -> void:
	var winner := _view.order[0]
	var moment := Moment.new(_view.line(Words.WINS, winner), Moment.Rank.WIN)
	moment.late_s = Moment.ENDING_LATE_S
	# A second car may still come home in time after her line is due.
	moment.answer_ready = func() -> bool:
		var sim := _view.session.sim
		return sim.finish_times_s.size() > 1 or _view.session.race_over() \
				or _view.now() - sim.finish_times_s[winner] >= AFTER_WINNER_S
	moment.reply = func() -> Line:
		_view.rank()
		var times := _view.session.sim.finish_times_s
		var second := _view.order[1]
		var close: bool = times.has(second) and times[second] - times[winner] <= AFTER_WINNER_S
		return Line.new(Words.WHAT_A_RACE) if close else null
	_talk.say(moment)
