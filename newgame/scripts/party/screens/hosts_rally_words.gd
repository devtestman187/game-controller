## The names of the Rally's recordings, as hosts_line.gd takes them.
extends RefCounted

const Line := preload("res://scripts/sound/hosts_line.gd")

const TAKES_LEAD := "man-{color}-takes-the-lead"
const OUT_IN_FRONT := "man-{color}-is-out-in-front"
const BUMPS := "man-{color}-bumps-the-wall"
const FROM_BEHIND := "man-{color}-is-coming-from-behind"
const WINS := "man-{color}-wins"
const HALF_BEHIND := "woman-but-look-out-{color}s-only-half-a-second-behind"
const AND_LEADS := "woman-and-{color}-takes-the-lead"
const IN_GRAVEL := "man-oh-no-the-leaders-in-the-gravel"
const THIRD_TRIP := "woman-thats-three-trips-into-the-gravel-so-far"
const BESIDE := "man-theyre-side-by-side"
const CLOSE := "man-its-going-to-be-close"
const LAST_LAP := "woman-this-is-the-last-lap"
const WHAT_A_RACE := "woman-what-a-race"
const COUNT := "man-count-%d"
const GO := "man-go"


## The names of all of them.
static func slugs() -> Array[String]:
	var out: Array[String] = [IN_GRAVEL, THIRD_TRIP, BESIDE, CLOSE, LAST_LAP, WHAT_A_RACE, GO]
	for number in range(1, 4):
		out.append(COUNT % number)
	for color in Line.COLOR_WORDS.size():
		for words: String in [TAKES_LEAD, OUT_IN_FRONT, BUMPS, FROM_BEHIND, WINS, HALF_BEHIND, AND_LEADS]:
			out.append(Line.new(words, color).slug())
	return out
