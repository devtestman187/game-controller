## The parts of the trophy houses' speed trial and the one SPEED-FINAL line each prints.
extends RefCounted

const SpeedLog := preload("res://scripts/speed_log.gd")

const PART_S := 10.0
## Left out after a street is built, so that its first pictures (and their shaders) are not in the numbers.
const SETTLE_S := 2.0
## Floors a house has in the street of this many houses.
const FLOORS_OF: Dictionary[int, int] = {4: 5, 8: 8}
## A part is named by its houses and whether the camera glides.
const PARTS: Array[Array] = [[4, false], [4, true], [8, false], [8, true]]


static func name_of(houses: int, glide: bool) -> String:
	return "%dhouses_%s" % [houses, "glide" if glide else "still"]


## The line of one part from its picture times; `shown` holds the fields that are not about time, in print order.
static func line(part: String, ms: Array[float], shown: Dictionary) -> String:
	var n := SpeedLog.stats(ms)
	var frames: int = n.frames
	var late: int = n.over20
	var total := 0.0
	for one in ms:
		total += one
	var out := "SPEED-FINAL scene=houses part=%s seconds=%.1f frames=%d avg_ms=%.2f p95_ms=%.2f max_ms=%.2f" % [
		part, total / 1000.0, frames, n.avg_ms, n.p95_ms, n.max_ms]
	out += " late=%d late100=%.1f over33=%d" % [late, 100.0 * late / maxi(frames, 1), n.over33]
	for key: String in shown:
		out += " %s=%s" % [key, shown[key]]
	return out
