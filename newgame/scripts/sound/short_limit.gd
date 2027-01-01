## How often a short sound may start, and how many at once, and when a car's drift may be heard: the limits of
## effects_list.gd, counted in the player's time.
extends RefCounted

const List := preload("res://scripts/sound/effects_list.gd")

## Float slack for sums of picture times.
const SLACK_S := 0.0001

var _now_s := 0.0
## When each kind started last.
var _started_s: Dictionary[StringName, float] = {}
## By car: since when its drift holds, and when its last tire sound began to fade.
var _drift_s: Dictionary[String, float] = {}
var _faded_s: Dictionary[String, float] = {}


func pass_time(delta_s: float) -> void:
	_now_s += delta_s


## Whether one more of `kind` may start, with `of_kind` of its kind and `in_all` short ones sounding.
func allows(kind: StringName, of_kind: int, in_all: int, crowded: bool) -> bool:
	if of_kind >= List.KIND_VOICES_MOST or in_all >= List.SHORT_VOICES_MOST:
		return false
	return not _started_s.has(kind) or _now_s - _started_s[kind] >= List.gap_s(kind, crowded) - SLACK_S


func took(kind: StringName) -> void:
	_started_s[kind] = _now_s


## Ask at every picture in which `car` drifts: whether its tires may be heard now.
func tires_may(car: String) -> bool:
	if not _drift_s.has(car):
		_drift_s[car] = _now_s
	if _now_s - _drift_s[car] < List.TIRE_HOLD_S - SLACK_S:
		return false
	return not _faded_s.has(car) or _now_s - _faded_s[car] >= List.TIRE_REST_S - SLACK_S


func drift_over(car: String) -> void:
	_drift_s.erase(car)


## No car is watched any more, or the race stands: every drift starts to hold anew.
func drifts_over() -> void:
	_drift_s.clear()


func tires_faded(car: String) -> void:
	_faded_s[car] = _now_s
