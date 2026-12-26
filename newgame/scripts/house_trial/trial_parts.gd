## The parts of the trophy houses' speed trial and the one SPEED-FINAL line each prints.
extends RefCounted

const SpeedLog := preload("res://scripts/speed_log.gd")
const HouseMoment := preload("res://scripts/house/house_moment.gd")

## A street's part; the town's parts are as long as what they show.
const PART_S := 10.0
const LAST_S := 6.0
const END_S := 10.0
## Left out after a street or a town is built, so that its first pictures (and their shaders) are not in the numbers.
const SETTLE_S := 2.0
## Floors a house has in the street of this many houses.
const FLOORS_OF: Dictionary[int, int] = {4: 5, 8: 8}
## The street's parts: the houses and whether the camera glides.
const STREETS: Dictionary[String, Array] = {"4houses_still": [4, false], "4houses_glide": [4, true],
	"8houses_still": [8, false], "8houses_glide": [8, true]}
## The town's parts, made of the party's own pages' pieces (trial_town.gd).
const MOMENT := "moment-4"
const LAST := "last-4"
const END_4 := "end-4"
const END_8 := "end-8"
## The building of a town, one step a picture: it has no length of its own.
const BUILD := "build-4"
## Every part, in the order they run; the street's come first, as old numbers are compared with them. The building
## comes before the other towns, which would leave it meshes already made.
const NAMES: Array[String] = ["4houses_still", "4houses_glide", "8houses_still", "8houses_glide", BUILD, MOMENT,
	LAST, END_4, END_8]


## The parts to run for --parts: the named ones in the trial's order; all when none is named that there is.
static func chosen(wanted: PackedStringArray) -> Array[String]:
	for name in wanted:
		if not name in NAMES:
			push_warning("no such part: " + name)
	var out: Array[String] = []
	out.assign(NAMES.filter(func(name: String) -> bool: return name in wanted))
	return out if not out.is_empty() else NAMES.duplicate()


static func length_s(name: String) -> float:
	match name:
		MOMENT:
			return HouseMoment.TOTAL_S
		LAST:
			return LAST_S
		END_4, END_8:
			return END_S
	return PART_S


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
