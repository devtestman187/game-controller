## One thing worth saying, told to the player of the lines (hosts_talk.gd): the first sentence, maybe an answer, how
## much it matters, and how to ask whether each still holds when its turn comes.
extends RefCounted

const Line := preload("res://scripts/sound/hosts_line.gd")

## A more important moment waits for the running sentence, never cuts it, and takes the place of a lesser one.
enum Rank { MINOR, NEWS, CLOSE, MUST, WIN }

var lead: Line
## Asked when the lead's turn comes, where it waited: false and it is left out. None means it holds.
var still := Callable()
## Asked when the answer's turn comes: gives the answer's Line, or null where it is not true any more.
var reply := Callable()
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
