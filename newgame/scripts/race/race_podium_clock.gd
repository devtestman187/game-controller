## The one clock of the Rally's ending, between the race being over and the party getting its result. The rules move it
## with the host's picture time; the podium's picture only reads it. No node, no clock of its own.
extends RefCounted

## The whole ending: a second to the pond, four of show, one back to day.
const LENGTH_MS := 6000
## A press skips only from here on: a child who is still tapping must not miss the ending (as shape_finale.gd).
const SKIP_AFTER_MS := 1200

var length_ms := LENGTH_MS
## How far it has run.
var at_ms := 0


func _init(long_ms := LENGTH_MS) -> void:
	length_ms = long_ms


func step(delta_ms: int) -> void:
	at_ms = mini(at_ms + delta_ms, length_ms)


func over() -> bool:
	return at_ms >= length_ms


## Nobody is there to watch it any more: it is over.
func finish() -> void:
	at_ms = length_ms


## A press on the big screen: ends it from SKIP_AFTER_MS on. True when it did.
func press() -> bool:
	if over() or at_ms < SKIP_AFTER_MS:
		return false
	at_ms = length_ms
	return true
