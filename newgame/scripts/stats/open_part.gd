## What of an unfinished record may be written: of a player without a yes no tally, nothing handed in and no entry in a
## round. Players on the host device follow the host's answer, which the caller has asked already.
extends RefCounted

const SharedPart := preload("res://scripts/stats/shared_part.gd")


## {record, players, handed}, each a copy. `players`: the recorder's tallies, by number as text. `handed`: by number.
## `all_local`: a party alone.
static func of(record: Dictionary, players: Dictionary, handed: Dictionary[int, Dictionary],
		all_local: bool) -> Dictionary:
	var sharing: Array = []
	var tallies := {}
	var given_in := {}
	for key: String in players:
		var number := key.to_int()
		var given: Dictionary = handed.get(number, {})
		var local := all_local or SharedPart.is_yes(given.get("local"))
		if not local and not SharedPart.is_yes(given.get("share")):
			continue
		sharing.append({"player": number, "share": true})
		tallies[key] = players[key]
		if not given.is_empty():
			given_in[number] = given
	var out := record.duplicate()
	out["rounds"] = SharedPart.of({"players": sharing, "rounds": record["rounds"]})["rounds"]
	return {"record": out, "players": tallies, "handed": given_in}
