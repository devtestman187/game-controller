## The waits between the tries to reach a lost host, and how many are left.
extends RefCounted

## The waits of today's app. Each try past the list waits as long as the last one.
const RETRY_DELAYS_MS: Array[int] = [250, 500, 1000, 2000, 3000]
## About half a minute of trying, then the player is told.
const MAX_RETRIES := 8

var _used := 0
var _wait_ms := 0


func reset() -> void:
	_used = 0


## Takes the next try and starts its wait. False when none is left.
func take() -> bool:
	if _used >= MAX_RETRIES:
		return false
	_wait_ms = RETRY_DELAYS_MS[mini(_used, RETRY_DELAYS_MS.size() - 1)]
	_used += 1
	return true


## True once the wait is over.
func pass_time(delta_ms: int) -> bool:
	_wait_ms -= delta_ms
	return _wait_ms <= 0
