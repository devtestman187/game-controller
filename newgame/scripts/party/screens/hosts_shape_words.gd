## The names of the Shape Race's recordings, as hosts_line.gd takes them.
extends RefCounted

const Line := preload("res://scripts/sound/hosts_line.gd")

const SIDES: Array[String] = ["left", "right"]

const READY := "man-ready-set-build"
const LONG := "man-{color}-has-the-long-rectangle-but-where-does-it-go"
const SPIN := "woman-spin-it-around-to-make-it-fit"
const NICE_TRY := "woman-nice-try-but-not-there"
const FITS := "man-it-fits"
const TWO := "man-two-at-once-great-teamwork"
const TIED := "man-its-all-tied-up"
const LEADS := "man-%s-takes-the-lead"
const HALF := "woman-half-the-picture-is-done"
const ONE_LEFT := "woman-just-one-piece-to-go"
const TEN := "man-ten-more-seconds"
const DID_IT := "man-they-did-it"
const WINS := "woman-%s-wins-great-job-everybody"
const EVERYBODY := "woman-great-job-everybody"
## By puzzle id, the pictures there is only one of: "It's the sun!", and "It's a boat!" for the others.
const THE_ONE: Array[String] = ["sun"]


## The names of all of them but the pictures', which are asked for as their round opens.
static func slugs() -> Array[String]:
	var out: Array[String] = [READY, SPIN, NICE_TRY, FITS, TWO, TIED, HALF, ONE_LEFT, TEN, DID_IT, EVERYBODY]
	for side in SIDES:
		out.append(LEADS % side)
		out.append(WINS % side)
	for color in Line.COLOR_WORDS.size():
		out.append(Line.new(LONG, color).slug())
	return out


static func name_line(puzzle_id: String) -> String:
	return "woman-its-%s-%s" % ["the" if THE_ONE.has(puzzle_id) else "a", puzzle_id]
