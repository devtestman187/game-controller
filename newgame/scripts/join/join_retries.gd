## The client's waits: between the tries to reach a lost host, which end after half a minute, and between the asks
## while a party is on. All time is the step time.
extends RefCounted

## The waits of today's app. Each try past the list waits as long as the last one.
const RETRY_DELAYS_MS: Array[int] = [250, 500, 1000, 2000, 3000]
## How long a lost host is looked for, waits and tries together, however fast the tries fail.
const LOOK_MS := 30000
## Between two asks while a party is on: the phone gets in soon after a lobby opens.
const PARTY_WAIT_MS := 3000

var _used := 0
var _wait_ms := 0
var _looking := false
var _looked_ms := 0


## The host answered, or the caller starts over: nothing is being looked for.
func reset() -> void:
	_used = 0
	_looking = false
	_looked_ms = 0


## Starts the wait before the next try. The first one after a reset starts the half minute.
func next_try() -> void:
	_looking = true
	_wait_ms = RETRY_DELAYS_MS[mini(_used, RETRY_DELAYS_MS.size() - 1)]
	_used += 1


## Starts the wait before the next ask. The host answered, so it is not lost.
func next_ask() -> void:
	reset()
	_wait_ms = PARTY_WAIT_MS


## True once the wait is over.
func pass_time(delta_ms: int) -> bool:
	_wait_ms -= delta_ms
	return _wait_ms <= 0


func pass_look(delta_ms: int) -> void:
	if _looking:
		_looked_ms += delta_ms


func is_given_up() -> bool:
	return _looking and _looked_ms >= LOOK_MS
