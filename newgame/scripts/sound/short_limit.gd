## How often a short sound may start, and how many at once: the limits of effects_list.gd, counted in the player's time.
extends RefCounted

const List := preload("res://scripts/sound/effects_list.gd")

## Float slack for sums of picture times.
const SLACK_S := 0.0001

var _now_s := 0.0
## When each kind started last.
var _started_s: Dictionary[StringName, float] = {}


func pass_time(delta_s: float) -> void:
	_now_s += delta_s


## Whether one more of `kind` may start, with `of_kind` of its kind and `in_all` short ones sounding.
func allows(kind: StringName, of_kind: int, in_all: int) -> bool:
	if of_kind >= List.KIND_VOICES_MOST or in_all >= List.SHORT_VOICES_MOST:
		return false
	return not _started_s.has(kind) or _now_s - _started_s[kind] >= List.gap_s(kind) - SLACK_S


func took(kind: StringName) -> void:
	_started_s[kind] = _now_s
