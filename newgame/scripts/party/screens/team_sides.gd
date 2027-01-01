## The two sides of a Shape Race as the pages know them: their words, and who picked which by the host's last looks.
extends RefCounted

const Teams := preload("res://scripts/party/party_teams.gd")
const Message := preload("res://scripts/join/message.gd")

## Of LEFT and RIGHT.
const WORDS: Array[String] = ["Left", "Right"]


## The side that color's player picked; NO_SIDE for a free color, for a pick that is no side and before any looks.
static func picked(looks: Message, color: int) -> int:
	var mark := "" if looks == null else looks.picks.substr(color, 1)
	var side := int(mark) if mark.is_valid_int() else Teams.NO_SIDE
	return side if side == Teams.LEFT or side == Teams.RIGHT else Teams.NO_SIDE
