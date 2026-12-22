## Holds what goes over the line to at most 60 times a second, however many pictures there are.
extends RefCounted

const SENDS_PER_S := 60
## One turn in ms times SENDS_PER_S, so whole ms of picture time add up exactly.
const TURN := 1000
## What a first picture of 16 ms lacks of a turn, so pictures of 16, 17, 17 ms (60 a second) all send.
const START_OWED := TURN - 16 * SENDS_PER_S

var _owed := START_OWED


## True when this picture, delta_ms after the last one, may send.
func due(delta_ms: int) -> bool:
	_owed += delta_ms * SENDS_PER_S
	if _owed < TURN:
		return false
	# A slow picture carries one turn at most, not a burst.
	_owed = mini(_owed - TURN, TURN)
	return true
