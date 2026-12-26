## The end of a party as plain times and rules: the crown waits a moment so that the town is seen, comes down in
## DOWN_S and sits. Alone, the crown hangs at the height of a tower of two stars a floor, one floor more than there are
## games; a tower that reaches it wins it.
extends RefCounted

## The town is seen with the crown in its sky for this long, then the way down takes this long.
const WAIT_S := 0.6
const DOWN_S := 1.2
const SITS_S := WAIT_S + DOWN_S


## The crown's way from its sky (0) onto the toys (1), `t` seconds after the town was seen.
static func down(t: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - WAIT_S) / DOWN_S, 0.0, 1.0))


static func sits(t: float) -> bool:
	# A hair early is in time: the seconds are sums of picture times.
	return t >= SITS_S - 0.001
