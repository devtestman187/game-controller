## One thing worth saying, told to the player of the lines (hosts_talk.gd): the first sentence, maybe an answer, how
## much it matters, and how to ask whether each still holds when its turn comes.
extends RefCounted

const Line := preload("res://scripts/sound/hosts_line.gd")

## A more important moment waits for the running sentence, never cuts it, and takes the place of a lesser one.
enum Rank { MINOR, NEWS, CLOSE, MUST, WIN }

## A lead that would start more than this after its moment is dropped: news grows stale, and a count's number must
## never come late. An ending stays true and waits longer, and so does news that is still asked about as it starts.
const LATE_S := 1.0
const STILL_TRUE_LATE_S := 3.0
const ENDING_LATE_S := 4.0
## Float slack for sums of picture times.
const SLACK_S := 0.001

var lead: Line
var late_s := LATE_S
## The time an exchange is still running does not count towards late_s: only the quiet after it does.
var patient := false
## Asked when the lead's turn comes, where it waited: false and it is left out. None means it holds.
var still := Callable()
## Asked when the answer's turn comes: gives the answer's Line, or null where it is not true any more.
var reply := Callable()
## Asked while the answer is due: false and it is asked again the next picture. None means at once. Whoever sets it has
## to let it turn true, or the exchange never ends.
var answer_ready := Callable()
## Asked after the answer, for a third sentence: as `reply`. An answer left out does not take it along.
var then := Callable()
var rank := Rank.MINOR
## Free of the quiet rules: the count, the last lap and the win.
var free := false
## Called as the lead starts.
var said := Callable()


func _init(first: Line, how_much := Rank.MINOR) -> void:
	lead = first
	rank = how_much
	free = how_much >= Rank.MUST


## Whether a lead that has waited this long is dropped.
func too_late(waited_s: float) -> bool:
	return waited_s > late_s + SLACK_S


## Whether the lead is still true.
func holds() -> bool:
	return not still.is_valid() or still.call()
