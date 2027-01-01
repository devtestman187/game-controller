## Counts and round trips of one stretch of a link: a 10 s window or a whole run. Its size never grows: the round
## trips are kept as a count for each millisecond, which still gives the exact p95 of whole milliseconds.
extends RefCounted

## An input with no answer for longer than this is lost. Longer than the 4000 ms of silence that ends a connection,
## so it is also the longest round trip there can be.
const LOST_AFTER_MS := 5000

var sent := 0
var received := 0
var lost := 0
var max_ms := 0
## Counted by the host only: states not sent because the phone was behind, and packets thrown away for their size.
var skipped := 0
var dropped := 0

var _total_ms := 0
## How many round trips took each whole millisecond, 0 to LOST_AFTER_MS.
var _counts := PackedInt32Array()


func _init() -> void:
	_counts.resize(LOST_AFTER_MS + 1)


func add_round_trip(ms: int) -> void:
	var held := clampi(ms, 0, LOST_AFTER_MS)
	_counts[held] += 1
	_total_ms += held
	max_ms = maxi(max_ms, held)
	received += 1


func avg_ms() -> float:
	return float(_total_ms) / received if received > 0 else 0.0


## Nearest rank: the round trip that 95 in 100 are no slower than.
func p95_ms() -> int:
	if received == 0:
		return 0
	var rank := ceili(received * 95 / 100.0)
	var seen := 0
	for ms in _counts.size():
		seen += _counts[ms]
		if seen >= rank:
			return ms
	return 0
