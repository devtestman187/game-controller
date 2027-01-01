## What the hosts say of trips into the gravel: the leader's, and the third one of any car. Made for one race, so that
## nothing of it is left for the next.
extends RefCounted

const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")
const Words := preload("res://scripts/party/screens/hosts_rally_words.gd")
const Said := preload("res://scripts/party/screens/hosts_rally_said.gd")
const View := preload("res://scripts/party/screens/hosts_rally_view.gd")
const Lead := preload("res://scripts/party/screens/hosts_rally_lead.gd")

## A new trip into the gravel needs this long out of it: a wheel in and out along the edge is one trip.
const OUT_OF_GRAVEL_S := 1.0
const TRIPS_TOLD := 3
## The third trip found the talk busy: it is told again this long after it.
const THIRD_WAITS_S := 8.0

var _view: View
var _said: Said
var _lead: Lead
## By car: when it was last in the gravel, and its trips there.
var _gravel_at: Dictionary[String, float] = {}
var _trips: Dictionary[String, int] = {}
var _third: Moment
var _third_until_s := Said.NEVER
var _third_said := false


func _init(view: View, said: Said, lead: Lead) -> void:
	_view = view
	_said = said
	_lead = lead


## The race is left: what is kept to be told again holds this object, and with it the race.
func drop() -> void:
	_third = null


## One picture; `lane`: nothing lesser is told just now.
func follow(lane: bool) -> void:
	_follow_third(lane)
	_follow_trips(lane)


# Told again for a while, so that it may follow the leader's own trip into the gravel.
func _follow_third(lane: bool) -> void:
	var now := _view.now()
	if not lane and not _third_said and now <= _third_until_s and not _said.held_off(now):
		_said.again(_third, now)


func _follow_trips(lane: bool) -> void:
	for id: String in _view.colors:
		var car := _view.car(id)
		# The grass first: most cars are not on it, and then nothing else is asked.
		if not car.edges.on_grass() or car.finished or car.airborne():
			continue
		var new_trip: bool = _view.now() - _gravel_at.get(id, Said.NEVER) >= OUT_OF_GRAVEL_S
		_gravel_at[id] = _view.now()
		if not new_trip:
			continue
		_trips[id] = _trips.get(id, 0) + 1
		if lane:
			continue
		if _trips[id] == TRIPS_TOLD and not _third_said:
			_third = Moment.new(Line.new(Words.THIRD_TRIP), Moment.Rank.NEWS)
			_third.still = func() -> bool: return _trips.get(id, 0) == TRIPS_TOLD
			_third.said = func() -> void: _third_said = true
			_third_until_s = _view.now() + THIRD_WAITS_S
			# Without holding off: the leader's gravel line of this same picture may take its place.
			_said.again(_third, _view.now())
		# The leader of the picture before; it is said only if that car still leads as it starts.
		if id == _lead.leader:
			_tell_leader_in_gravel(id)


func _tell_leader_in_gravel(id: String) -> void:
	var moment := Moment.new(Line.new(Words.IN_GRAVEL), Moment.Rank.NEWS)
	moment.still = func() -> bool: return _view.order[0] == id
	moment.reply = func() -> Line:
		_view.rank()
		var first := _view.order[0]
		if first == id:
			return null
		_lead.heard_of(first)
		var line := _view.line(Words.AND_LEADS, first)
		return line if _said.fresh(line, _view.now()) else null
	_said.tell(moment, _view.now())
