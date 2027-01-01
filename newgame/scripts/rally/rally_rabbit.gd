## The rabbit's crossing schedule: one crossing every period, the first one at a time the race's first draw picks.
extends RefCounted

const Same := preload("res://scripts/rally/rally_rabbit.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")

## When crossing 0 begins.
var first_start_s: float

# A crossing whose warning would begin before this time does not come. INF while the rabbit keeps away.
var _comes_from_s := -INF


func _init(first_start: float) -> void:
	first_start_s = first_start


## The schedule for a draw in 0..1. The first crossing is never sooner than the warning time, so every crossing is
## warned in full. A replay hands in the recorded draw.
static func from_draw(draw: float) -> Same:
	return new(Rules.RABBIT_WARN_S + draw * Rules.RABBIT_PERIOD_S)


## Takes one draw from the race's seeded generator.
static func from_rng(rng: RandomNumberGenerator) -> Same:
	return from_draw(rng.randf())


## When crossing `k` (from 0) begins.
func start_of(k: int) -> float:
	return first_start_s + k * Rules.RABBIT_PERIOD_S


## No crossing comes until come_back.
func keep_away() -> void:
	_comes_from_s = INF


## From `time` the schedule runs again. A crossing already due for its warning is left out, so that each one that
## comes is warned in full.
func come_back(time: float) -> void:
	_comes_from_s = time


func kept_away() -> bool:
	return _comes_from_s == INF


## The crossing under way at `time`, or -1.
func active_index_at(time: float) -> int:
	if time < first_start_s:
		return -1
	var k := floori((time - first_start_s) / Rules.RABBIT_PERIOD_S)
	return k if time < start_of(k) + Rules.RABBIT_CROSS_S and _comes(start_of(k)) else -1


func active_at(time: float) -> bool:
	return active_index_at(time) >= 0


## True from the warning time before a crossing until it begins.
func warning_at(time: float) -> bool:
	var start := _next_start_after(time)
	return time >= start - Rules.RABBIT_WARN_S and time < start and _comes(start)


func _comes(start: float) -> bool:
	return start - Rules.RABBIT_WARN_S >= _comes_from_s


## Seconds until the crossing while warning, else 0.
func warning_remaining_at(time: float) -> float:
	return _next_start_after(time) - time if warning_at(time) else 0.0


func _next_start_after(time: float) -> float:
	if time < first_start_s:
		return first_start_s
	return start_of(floori((time - first_start_s) / Rules.RABBIT_PERIOD_S) + 1)
