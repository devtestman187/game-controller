## The round trips of a phone's last pings, for the median and the 95th of them. The phone measures them while a game
## runs, from its own pings and the host's answers.
extends RefCounted

const Checks := preload("res://scripts/join/stats_checks.gd")

const KEPT := 100

var _ms := PackedInt32Array()
## Where the next one goes once KEPT are held: over the oldest.
var _next := 0


func add(ms: int) -> void:
	var held := clampi(ms, 0, Checks.MOST_PING_MS)
	if _ms.size() < KEPT:
		_ms.append(held)
		return
	_ms[_next] = held
	_next = (_next + 1) % KEPT


## {"median": ms, "p95": ms} by nearest rank, as LinkTally takes a p95; empty before the first.
func result() -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	if _ms.is_empty():
		return out
	var sorted := _ms.duplicate()
	sorted.sort()
	out["median"] = sorted[ceili(sorted.size() * 50 / 100.0) - 1]
	out["p95"] = sorted[ceili(sorted.size() * 95 / 100.0) - 1]
	return out
