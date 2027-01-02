## What the phones have said about their play, kept by the host per player number, so it stays through a reconnect.
## Nothing is kept from a player before their yes, and a no takes it all back. A tally's number counts once. The counts
## are one party's; the yes lasts while the server does. The messages come checked by the codec.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")
const Checks := preload("res://scripts/join/stats_checks.gd")

## Far above the players one host ever numbers, so that a phone joining again and again cannot fill memory.
const MAX_PLAYERS := 64
## Seven games with every part in several messages stay under 200.
const MAX_TALLIES := 600
## The device part's keys that are the player's settings; the install id stands alone, the rest is the device.
const SETTINGS: Array[String] = ["camera", "tilt", "stick", "floating"]


## One player's party.
class Record:
	## The numbers of the tallies counted.
	var numbers: Dictionary[int, bool] = {}
	## By game, in TouchCount.result()'s shape.
	var touch: Dictionary = {}
	## By part (Checks.OTHER_PARTS), the newest word on each entry.
	var others: Dictionary = {}


## Called before a party's counts go, for who keeps a record of them. `withdrawn`, with the player's number, is called
## at a no and at a yes after a no: what is kept of that player until then is to go.
var before_clear: Callable
var withdrawn: Callable

var _yes: Dictionary[int, bool] = {}
## Who has said no, until they say yes; it outlasts a party.
var _no: Dictionary[int, bool] = {}
var _records: Dictionary[int, Record] = {}


func take(player: int, message: Message) -> void:
	if player < 1:
		return
	if message.type == Message.SHARE:
		_take_share(player, message.yes)
	elif message.type == Message.TALLY and _yes.has(player):
		_take_tally(player, message)


## A player's own: "share" and "touch" always, and each of "device" (kind, model, os, screen), "install", "settings"
## (camera, tilt, stick, floating), "join" (tries, tookS, failed), "errors", "fun" and "ping" (median, p95) that the
## phone has said. A copy.
func of(player: int) -> Dictionary:
	var out := {"share": _yes.has(player), "touch": {}}
	var record: Record = _records.get(player)
	if record == null:
		return out
	out["touch"] = record.touch.duplicate(true)
	var device := _part_of(record, Checks.DEVICE)
	var settings := {}
	for key in SETTINGS:
		if device.has(key):
			settings[key] = device[key]
			device.erase(key)
	if device.has(Checks.INSTALL_KEY):
		out["install"] = device[Checks.INSTALL_KEY]
		device.erase(Checks.INSTALL_KEY)
	if not device.is_empty():
		out["device"] = device
	if not settings.is_empty():
		out["settings"] = settings
	var joined := _part_of(record, Checks.JOIN)
	if record.others.has(Checks.FAIL):
		joined["failed"] = _part_of(record, Checks.FAIL)
	if not joined.is_empty():
		out["join"] = joined
	out.merge(_part_of(record, Checks.MORE))
	if record.others.has(Checks.PING):
		out["ping"] = _part_of(record, Checks.PING)
	return out


# A copy of one part's entries; empty while the phone has not said any.
static func _part_of(record: Record, part: String) -> Dictionary:
	var held: Dictionary = record.others.get(part, {})
	return held.duplicate()


## The counts of the party before are gone; who said yes has still said it.
func new_party() -> void:
	if before_clear.is_valid():
		before_clear.call()
	_records.clear()


## For a new server: nobody has said anything.
func clear() -> void:
	_yes.clear()
	_no.clear()
	_records.clear()


func _take_share(player: int, yes: bool) -> void:
	if not yes:
		_yes.erase(player)
		_records.erase(player)
		if _no.size() < MAX_PLAYERS:
			_no[player] = true
		_withdraw(player)
	elif _yes.size() < MAX_PLAYERS:
		_yes[player] = true
		if _no.erase(player):
			_withdraw(player)


func _withdraw(player: int) -> void:
	if withdrawn.is_valid():
		withdrawn.call(player)


func _take_tally(player: int, message: Message) -> void:
	var record: Record = _records.get(player)
	if record == null:
		record = Record.new()
		_records[player] = record
	if record.numbers.has(message.n) or record.numbers.size() >= MAX_TALLIES:
		return
	record.numbers[message.n] = true
	if message.mode == "":
		var held: Dictionary = record.others.get_or_add(message.part, {})
		for key: String in message.data:
			held[key] = _typed(key, message.data[key])
		return
	_add_game(record.touch.get_or_add(message.mode, _empty_game()), message)


# A second game of a kind adds to the first; of the longest holds the longer stays.
func _add_game(game: Dictionary, message: Message) -> void:
	var into: Dictionary = game
	if message.part != Checks.PLAY:
		into = game[message.part]
	for key: String in message.data:
		var value: float = message.data[key]
		var before: float = into.get(key, 0)
		var seconds := Checks.SECOND_MAPS.has(message.part) or Checks.PLAY_SECONDS.has(key)
		var total := maxf(before, value) if message.part == "hm" else before + value
		if seconds:
			into[key] = snappedf(minf(total, Checks.MOST_SECONDS), 0.01)
		else:
			into[key] = mini(int(total), Checks.MOST_COUNT)


static func _empty_game() -> Dictionary:
	var game := {"t": 0}
	for part in Checks.GAME_PARTS:
		if part != Checks.PLAY:
			game[part] = {}
	for key in Checks.PLAY_SECONDS:
		game[key] = 0.0
	return game


# The wire's numbers are all floats: whole ones are whole again, seconds stay seconds.
static func _typed(key: String, value: Variant) -> Variant:
	if typeof(value) != TYPE_FLOAT or key == "tookS":
		return value
	var number: float = value
	return int(number)
