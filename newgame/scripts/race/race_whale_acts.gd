## What the whale is doing, read from the race: at rest, a lap act or the celebration. No nodes, no clock, no chance:
## time comes only from the picture's step. A lap act begins when the leader starts a new lap; the celebration when
## the first car finishes. It takes the place of a lap act, and a lap during any act is dropped.
extends RefCounted

const RaceSession := preload("res://scripts/race/race_session.gd")

enum Kind { REST, LAP, CELEBRATION }

const LAP_S := 1.5
const CELEBRATION_S := 4.0
## When each jump leaves the water and comes back, in seconds into its act.
const LAP_JUMPS: Array[Vector2] = [Vector2(0.15, 1.15)]
const CELEBRATION_JUMPS: Array[Vector2] = [Vector2(0.3, 1.7), Vector2(2.1, 3.5)]
## How long the spout takes to open and to close again, in seconds.
const LAP_OPEN_S := Vector2(0.25, 0.4)
const CELEBRATION_OPEN_S := Vector2(0.4, 0.6)

var kind := Kind.REST
## Seconds into the act.
var at_s := 0.0
## The id of the car that finished first; empty before that.
var winner := ""

var _session: RaceSession
var _lap := 0


## Moves the act on by the step, then starts one if the race calls for it. A race not seen before starts at rest,
## whatever has happened in it.
func step(step_s: float, session: RaceSession) -> void:
	if session != _session:
		_session = session
		_rest()
		_lap = _highest_lap()
		winner = _first_finished()
		return
	if kind != Kind.REST:
		at_s += step_s
		if at_s >= (LAP_S if kind == Kind.LAP else CELEBRATION_S):
			_rest()
	var lap := _highest_lap()
	var first := _first_finished() if winner.is_empty() else ""
	if not first.is_empty():
		winner = first
		kind = Kind.CELEBRATION
		at_s = 0.0
	elif lap > _lap and kind == Kind.REST:
		kind = Kind.LAP
		at_s = 0.0
	_lap = maxi(_lap, lap)


## How high the whale is off its place, as a share of the highest jump of this act.
func jump() -> float:
	var u := _jump_share()
	return 4.0 * u * (1.0 - u)


## How far round the whale has turned: once round in each of the celebration's jumps.
func turn_rad() -> float:
	return TAU * smoothstep(0.0, 1.0, _jump_share()) if kind == Kind.CELEBRATION else 0.0


## How far the spout is open, from 0 (at rest) to 1.
func open() -> float:
	if kind == Kind.REST:
		return 0.0
	var lap := kind == Kind.LAP
	var times := LAP_OPEN_S if lap else CELEBRATION_OPEN_S
	var left := (LAP_S if lap else CELEBRATION_S) - at_s
	return clampf(minf(at_s / times.x, left / times.y), 0.0, 1.0)


# How far through the jump under way, from 0 to 1; 0 between jumps.
func _jump_share() -> float:
	if kind == Kind.REST:
		return 0.0
	for span: Vector2 in LAP_JUMPS if kind == Kind.LAP else CELEBRATION_JUMPS:
		if at_s > span.x and at_s < span.y:
			return (at_s - span.x) / (span.y - span.x)
	return 0.0


func _rest() -> void:
	kind = Kind.REST
	at_s = 0.0


func _highest_lap() -> int:
	var out := 0
	for id: String in _session.sim.cars:
		out = maxi(out, _session.sim.cars[id].laps_completed)
	return out


func _first_finished() -> String:
	# Ranking makes a new list, so it waits until somebody has finished.
	if not _anyone_finished():
		return ""
	for id: String in _session.places():
		if _session.sim.cars[id].finished:
			return id
	return ""


func _anyone_finished() -> bool:
	for id: String in _session.sim.cars:
		if _session.sim.cars[id].finished:
			return true
	return false
