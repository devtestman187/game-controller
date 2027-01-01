## The race's part of the sound effects: the crowds of its start and first car home, the drifts and the gravel, the
## count, and what happens to the cars a person on this screen watches. It only reads the race, and is told the events.
## It may be asked any number of times in one picture: nothing is heard twice.
extends RefCounted

const Player := preload("res://scripts/sound/effects_player.gd")
const List := preload("res://scripts/sound/effects_list.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const Drift := preload("res://scripts/race/race_drift.gd")

## How long the crowd of the start takes to go once the cars are off.
const OPENING_FADE_S := 0.3
## A car slower than this share of its cruise speed hardly rolls, and crunches no gravel.
const GRAVEL_SPEED_SHARE := 0.1
## What each moment of the rules sounds like; the others have no sound.
const SOUND_OF: Dictionary[RallyCar.Event, StringName] = {
	RallyCar.Event.BUMP: List.BUMP, RallyCar.Event.WALL_BUMP: List.HEDGE, RallyCar.Event.TAKEOFF: List.TAKEOFF,
	RallyCar.Event.LANDING: List.LANDING, RallyCar.Event.RELEASE_BOOST: List.BOOST,
	RallyCar.Event.PAD_BOOST: List.BOOST,
}

var _player: Player
## The race being heard, and which of its two crowds it has had.
var _session: RaceSession
var _opened := false
var _finished := false
## Events heard of and not yet sounded.
var _events: Array[RallySimEvent] = []
## The players' cars in their order, and every car of the race.
var _driven: Array[RallyCar] = []
var _all: Array[RallyCar] = []
## By player: their bolts as last seen, and 1 while their car was last told to drift.
var _bolts := PackedInt32Array()
var _skidding := PackedByteArray()
var _on_gravel := false
## The number of the count last seen, 0 for none, and whether a start count runs, which ends with "Go!".
var _number := 0
var _counting := false


func _init(player: Player) -> void:
	_player = player


func hear(events: Array[RallySimEvent]) -> void:
	_events.append_array(events)


## No race is on the screen. Asked at every such picture, so it ends a race's sounds once: a short sound played on
## another page goes on.
func leave() -> void:
	_events.clear()
	if _session == null:
		return
	_session = null
	_let_cars_go()
	_player.crowd(false)
	_player.rest()
	_player.fade_out(List.OPENING, OPENING_FADE_S)
	_player.cut_short()


## One picture of the race. `for_one`: the screen shows one player's own car, not the whole track. `resume_left_ms`:
## what is left of the count that holds the race after a pause.
func picture(session: RaceSession, for_one: bool, resume_left_ms: int) -> void:
	if session != _session:
		_take_up(session)
	_player.crowd(not for_one and session.players.size() > 1)
	_follow_count(session, resume_left_ms)
	if session.countdown_left_s() <= 0.0:
		_player.fade_out(List.OPENING, OPENING_FADE_S)
	elif not _opened and not _player.held():
		_opened = true
		_player.play(List.OPENING)
	if not _finished and not session.sim.finish_ticks.is_empty():
		_finished = true
		_player.play(List.FINISH)
	if session.race_over():
		_player.rest()
	else:
		_follow_cars(session, for_one)
		_follow_bolts(session, for_one)
		for event in _events:
			_sound(session, for_one, event)
	_events.clear()


func _take_up(session: RaceSession) -> void:
	_session = session
	_player.cut_short()
	_opened = false
	# A race come upon with a car already home has had its cheer.
	_finished = not session.sim.finish_ticks.is_empty()
	_number = 0
	_counting = false
	_let_cars_go()
	for player in session.players:
		_driven.append(session.sim.cars[player.id])
		_bolts.append(session.bolts_of(player.id))
	_all.assign(session.sim.cars.values())
	# What still sounds of another race is ended in the first picture.
	_skidding.resize(_driven.size())
	_skidding.fill(1)
	_on_gravel = true


func _let_cars_go() -> void:
	_driven.clear()
	_all.clear()
	_bolts.clear()


# The numbers the page shows, and "Go!" as the start count ends. After a pause the count starts again, and so here.
func _follow_count(session: RaceSession, resume_left_ms: int) -> void:
	if _player.short_paused():
		_number = 0
		return
	var left_s := session.countdown_left_s()
	var number := ceili(left_s) if left_s > 0.0 else ceili(resume_left_ms / 1000.0)
	if left_s > 0.0:
		_counting = true
	elif _counting:
		_counting = false
		_player.play(List.GO)
	if number != _number:
		_number = number
		if number > 0:
			_player.play(List.COUNT)


# Drifts are heard from the cars a person here watches. Not while the computer drives one: it ends a drift it did not
# want after one step, which would stutter. Gravel is heard from every car in sight, which in the race for one is taken
# to be its own.
# What lasts is told in every picture, its end once, and nothing while the cars only drive.
func _follow_cars(session: RaceSession, for_one: bool) -> void:
	for i in 1 if for_one else _driven.size():
		var skids := Drift.skids(_driven[i]) and not session.is_away(session.players[i].id)
		if skids or _skidding[i] == 1:
			_skidding[i] = int(skids)
			_player.drift(session.players[i].id, skids)
	var gravel := _crunches(_driven[0])
	if not for_one:
		for car in _all:
			gravel = gravel or _crunches(car)
	if gravel or _on_gravel:
		_on_gravel = gravel
		_player.gravel(gravel)


static func _crunches(car: RallyCar) -> bool:
	return car.edges.on_grass() and not car.airborne() and car.speed >= car.cruise * GRAVEL_SPEED_SHARE


# The rules tell of no bolt, nor of the boost that a few of them earn, so the players' counts are watched.
func _follow_bolts(session: RaceSession, for_one: bool) -> void:
	for i in _driven.size():
		var bolts := _driven[i].bolts
		var had := _bolts[i]
		if bolts == had:
			continue
		_bolts[i] = bolts
		if bolts > had and _watches(session, for_one, session.players[i].id):
			_player.play(List.BOLT)
			if _boosts_of(bolts) > _boosts_of(had):
				_player.play(List.BOOST)


static func _boosts_of(bolts: int) -> int:
	return floori(bolts / float(Rules.BOLTS_PER_BOOST))


# A bump is between two cars, and sounds once if either is watched.
func _sound(session: RaceSession, for_one: bool, event: RallySimEvent) -> void:
	if not SOUND_OF.has(event.kind):
		return
	if _watches(session, for_one, event.id) or _watches(session, for_one, event.other_id):
		_player.play(SOUND_OF[event.kind])


# A car of a person this screen shows, and not while the computer stands in; in the race for one its own car only.
func _watches(session: RaceSession, for_one: bool, id: String) -> bool:
	if session.is_away(id):
		return false
	for i in session.players.size():
		if session.players[i].id == id:
			return i == 0 or not for_one
	return false
