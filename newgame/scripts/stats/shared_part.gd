## The part of a party's record that may be sent: only what its players said yes to. The rule of
## packages/metrics/lib/src/uploadable.dart, for the new record. Nothing unclear counts as a yes.
##
## A player without a `share` of exactly true is left out with all their own numbers. A round always keeps its game,
## time and player count; a winner only if they share; winners only while two of them share; everything else about the
## round (leads, gapS, ...) only if every player in it shares. The recorder has already set `share` on the players of
## the host device from the host's answer.
extends RefCounted

## What a round keeps whoever refused.
const TOTALS: Array[String] = ["game", "timeS", "players"]
## A side needs two named members: one would say who the other was.
const LEAST_WINNERS := 2


## A copy; the record handed in is not changed.
static func of(record: Dictionary) -> Dictionary:
	var out := record.duplicate(true)
	var sharing := _sharing(out.get("players"))
	var players: Array = []
	for player in _objects(out.get("players")):
		if _said_yes(player):
			players.append(player)
	var rounds: Array = []
	for held in _objects(out.get("rounds")):
		rounds.append(_round(held, sharing))
	out["players"] = players
	out["rounds"] = rounds
	return out


static func _said_yes(player: Dictionary) -> bool:
	return typeof(player.get("share")) == TYPE_BOOL and player.get("share") == true


## Only a true that is a bool is a yes.
static func is_yes(value: Variant) -> bool:
	return typeof(value) == TYPE_BOOL and value == true


## The numbers of the players who share. A number that also stands on an entry without a yes is not among them.
static func _sharing(players: Variant) -> Dictionary[int, bool]:
	var yes: Dictionary[int, bool] = {}
	var no: Array[int] = []
	for player in _objects(players):
		var number := _number(player.get("player"))
		if _said_yes(player):
			yes[number] = true
		else:
			no.append(number)
	for number in no:
		yes.erase(number)
	yes.erase(-1)
	return yes


## A player's number, whether the record holds it as a whole or (read from a file) as a float. -1 for anything else.
static func _number(value: Variant) -> int:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return -1
	var number: float = value
	return int(number) if number == floorf(number) else -1


static func _round(held: Dictionary, sharing: Dictionary[int, bool]) -> Dictionary:
	var everyone := _everyone_shares(held, sharing)
	var out := {}
	for key: Variant in held:
		if everyone or TOTALS.has(key):
			out[key] = held[key]
	out.erase("winner")
	out.erase("winners")
	out.erase("each")
	if sharing.has(_number(held.get("winner"))):
		out["winner"] = held["winner"]
	var winners := _list(held.get("winners")).filter(
		func(number: Variant) -> bool: return sharing.has(_number(number)))
	if winners.size() >= LEAST_WINNERS:
		out["winners"] = winners
	var each := _objects(held.get("each")).filter(
		func(entry: Dictionary) -> bool: return sharing.has(_number(entry.get("player"))))
	if not each.is_empty():
		out["each"] = each
	return out


## Whether every player of the round is named in it and shares.
static func _everyone_shares(held: Dictionary, sharing: Dictionary[int, bool]) -> bool:
	var each := _objects(held.get("each"))
	if each.is_empty() or _number(held.get("players")) != each.size():
		return false
	return each.all(func(entry: Dictionary) -> bool: return sharing.has(_number(entry.get("player"))))


static func _list(value: Variant) -> Array:
	if value is Array:
		return value
	return []


## The dictionaries in a list; anything else, as a damaged file may hold, is skipped.
static func _objects(value: Variant) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Variant in _list(value):
		if entry is Dictionary:
			found.append(entry)
	return found
