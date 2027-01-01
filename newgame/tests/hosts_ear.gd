## Stands in for the player of the lines: it keeps every moment it is told of, as if each were said at once.
extends "res://scripts/sound/hosts_talk.gd"

var told: Array[Moment] = []
var forgot := 0
var held_now := false
## Told, but the talk is busy: nothing is said.
var deaf := false


func say(moment: Moment) -> void:
	told.append(moment)
	if not deaf:
		turn(moment)


## The turn of a moment that has waited this long: whether it starts, asked as the real player asks.
func turn(moment: Moment, waited_s := 0.0) -> bool:
	if moment.too_late(waited_s) or not moment.holds():
		return false
	if moment.said.is_valid():
		moment.said.call()
	started.emit(moment.lead.slug())
	return true


func is_held() -> bool:
	return held_now


func forget() -> void:
	forgot += 1


func new_game() -> void:
	pass


## The leads' slugs, in the order told.
func leads() -> Array[String]:
	var out: Array[String] = []
	for moment in told:
		out.append(moment.lead.slug())
	return out


## The slug the answer of the last moment would have now; "" for none.
func answer() -> String:
	if told.is_empty() or not told[-1].reply.is_valid():
		return ""
	var line: Line = told[-1].reply.call()
	return "" if line == null else line.slug()
