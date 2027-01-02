## One round while its game runs: the time, the late pictures, the game's counter, and what the result says.
extends RefCounted

const PartyHost := preload("res://scripts/party/party_host.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const StatList := preload("res://scripts/stats/stat_list.gd")
const RoundCount := preload("res://scripts/stats/round_count.gd")

## A picture over this is late.
const LATE_MS := 20
## The counter of each game, one line each; a game without one gets the base, which counts nothing.
const COUNTERS: Dictionary[int, GDScript] = {
	Result.Game.RALLY: preload("res://scripts/stats/rally_count.gd"),
	Result.Game.SHAPE_RACE: preload("res://scripts/stats/shape_count.gd"),
}

var count: RoundCount
var _kind: int
var _played: int
var _numbers: PackedInt32Array
var _time_ms := 0
var _drawn := 0
var _late := 0
var _worst_ms := 0
## Players whose own numbers of this round go.
var _gone: Array[int] = []


## Nothing of this player's own goes into the round's entry.
func without(number: int) -> void:
	_gone.append(number)


## Takes one player's entry and win out of a round's entry; how many played stays.
static func drop(held: Dictionary, number: int) -> void:
	if held.get("winner") == number:
		held.erase("winner")
	if held.has("winners"):
		var winners: Array = held["winners"]
		held["winners"] = winners.filter(func(other: Variant) -> bool: return other != number)
	var each: Array = held.get("each", [])
	held["each"] = each.filter(func(entry: Dictionary) -> bool: return entry["player"] != number)


func _init(host: PartyHost, numbers: PackedInt32Array) -> void:
	_kind = host.party.kind()
	_played = host.party.games_played
	_numbers = numbers
	var script: GDScript = COUNTERS.get(_kind, RoundCount)
	count = script.new()
	count.begin(host, _numbers)


## One picture of the running game: plain additions only.
func step(host: PartyHost, delta_ms: int) -> void:
	if delta_ms <= 0:
		return
	_time_ms += delta_ms
	_drawn += 1
	if delta_ms > LATE_MS:
		_late += 1
	_worst_ms = maxi(_worst_ms, delta_ms)
	count.step(host, delta_ms)


## The record's entry, as the party leaves the game: with its result if it was counted, else skipped.
func done(host: PartyHost) -> Dictionary:
	count.finish(host)
	var out := {
		"game": StatList.GAME_NAMES[_kind], "timeS": snappedf(_time_ms / 1000.0, 0.01), "players": _numbers.size(),
		"frames": {"drawn": _drawn, "late": _late, "worstMs": _worst_ms},
	}
	var result := host.party.last_result if host.party.games_played > _played else null
	if result == null:
		out["skipped"] = true
	else:
		_judge(result, out)
	_add(out, count.round_values)
	var each: Array = []
	for number in _numbers:
		var entry := {"player": number}
		_add(entry, count.each.get(number, {}))
		each.append(entry)
	out["each"] = each
	for number in _gone:
		drop(out, number)
	return out


func _add(into: Dictionary, values: Dictionary) -> void:
	for key: String in values:
		if StatList.is_listed(_kind, key):
			into[key] = values[key]


# A computer car, number 0, is no winner.
func _judge(result: Result, out: Dictionary) -> void:
	if result.kind == Result.Game.RALLY:
		if not result.places.is_empty() and result.places[0] > 0:
			out["winner"] = result.places[0]
		return
	out["puzzle"] = result.puzzle
	out["done"] = result.finished
	var winners: Array = []
	if result.teams == Result.Teams.SIDES:
		if result.winner == Result.DRAW:
			out["draw"] = true
		else:
			winners = Array(result.sides[result.winner])
	elif result.finished:
		winners = Array(result.sides[0]) if result.teams == Result.Teams.TOGETHER else result.places
	if winners.size() == 1:
		out["winner"] = winners[0]
	elif not winners.is_empty():
		out["winners"] = winners
