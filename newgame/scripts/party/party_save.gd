## A party as plain data and back. No file access: saved_json.gd does that. A save comes from a file anybody may have
## changed, so every field is checked by type and range before it is believed, and one bad field refuses it all.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Look := preload("res://scripts/party/party_look.gd")
const Looks := preload("res://scripts/party/party_looks.gd")
const Limits := preload("res://scripts/limits.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Codec := preload("res://scripts/join/codec.gd")
const PartyChecks := preload("res://scripts/join/party_checks.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Entry := preload("res://scripts/party/party_entry.gd")

## The version of these fields, for saved_json.gd. 3 added the entries, 4 the party's seed, 5 a look's animal and face.
## The two before are still read (3 gets a new seed); an older one is not offered.
const VERSION := 5
const NO_ANIMAL_VERSION := 4
const UNSEEDED_VERSION := 3
const SEED_KEY := "seed"
## The largest number the generator draws, and exact as the float JSON reads it as.
const MAX_SEED := 4294967295
## A restored party starts this far past the saved turn, so a request made before the restart is dropped.
const RESTORED_TURN_STEP := 1000
## Far more than any party reaches, and still exact as the float JSON reads it as.
const MAX_TURN := 1000000000
const MAX_NUMBER := 1000000
## Less than a phone can be told by one game's largest gain, so that the next game's points can still be told.
const MAX_POINTS := Codec.PARTY_MAX_POINTS - Codec.PARTY_MAX_GAIN
## The plan's longest name.
const MAX_NAME_LENGTH := 10
## A SHA-256 as hex.
const HASH_LENGTH := 64
const HEX_DIGITS := "0123456789abcdef"
const FIELDS: Array[String] = ["length", "turn", "kinds", "played", "highest", "players", SEED_KEY]
const PLAYER_FIELDS: Array[String] = ["number", "seat", "name", "parts", "points", "secret_hash", "rewards",
		"entries"]


static func to_data(party: Party) -> Dictionary:
	var players: Array = []
	for player in party.players:
		players.append(_player_data(player))
	return {
		"length": party.length, "turn": party.turn, "kinds": party.kinds.duplicate(), "played": party.games_played,
		"highest": party.highest_number, "players": players, SEED_KEY: party.party_seed,
	}


## The saved party with everybody away, on the board or, with every game played, at the end; null when the data is
## not wholly believed. Data with no seed, of the version before it, gets one by the host's chance.
static func from_data(data: Dictionary, rng: RandomNumberGenerator) -> Party:
	var seeded := data.has(SEED_KEY)
	var fields := FIELDS if seeded else FIELDS.filter(func(field: String) -> bool: return field != SEED_KEY)
	if not _has_exactly(data, fields) or (seeded and not _is_whole(data[SEED_KEY], 0, MAX_SEED)):
		return null
	var length: Variant = data["length"]
	if not _is_whole(length, 0, MAX_TURN) or not Party.LENGTHS.has(int(length)):
		return null
	var kinds := _kinds(data["kinds"])
	var bounds_ok := _is_whole(data["turn"], 0, MAX_TURN) and _is_whole(data["played"], 0, int(length)) \
			and _is_whole(data["highest"], 1, MAX_NUMBER)
	if kinds.is_empty() or not bounds_ok:
		return null
	var players := _players(data["players"], int(data["highest"]), int(data["played"]), int(length))
	if players.is_empty() or not _end_alike(players):
		return null
	Looks.settle(players)
	var party := Party.new(kinds, rng)
	party.length = int(length)
	party.turn = int(data["turn"]) + RESTORED_TURN_STEP
	party.games_played = int(data["played"])
	party.highest_number = int(data["highest"])
	party.players = players
	party.party_seed = int(data[SEED_KEY]) if seeded else rng.randi()
	party.phase = Party.Phase.END if party.games_played >= party.length else Party.Phase.BOARD
	return party


static func _player_data(player: Player) -> Dictionary:
	return {
		"number": player.number, "seat": player.seat, "name": player.name,
		"parts": player.look.data(),
		"points": player.points, "secret_hash": player.secret_hash,
		"rewards": player.rewards.map(func(reward: Reward) -> String: return reward.text()),
		"entries": player.entries.map(func(entry: Entry) -> String: return entry.text()),
	}


## The games in the order they take turns; empty when not believed.
static func _kinds(value: Variant) -> Array[int]:
	var kinds: Array[int] = []
	if not value is Array:
		return kinds
	var list: Array = value
	var longest: int = Party.LENGTHS.max()
	if list.size() > longest:
		return kinds
	for kind: Variant in list:
		if not _is_whole(kind, 0, Result.Game.size() - 1):
			return [] as Array[int]
		kinds.append(int(kind))
	return kinds


## Empty when the list or any player in it is not believed, or two share a number or a seat.
static func _players(value: Variant, highest: int, played: int, length: int) -> Array[Player]:
	var none: Array[Player] = []
	if not value is Array:
		return none
	var list: Array = value
	if list.size() > Party.SEATS:
		return none
	var players: Array[Player] = []
	for entry: Variant in list:
		var player := _player(entry, highest, played, length)
		if player == null:
			return none
		for other in players:
			if other.number == player.number or other.seat == player.seat:
				return none
		players.append(player)
	return players


## Every game gave everybody an entry or nobody, and a double one to all; only the last can be double.
static func _end_alike(players: Array[Player]) -> bool:
	var first := players[0].entries
	return players.all(func(player: Player) -> bool:
		return player.entries.size() == first.size() \
				and (first.is_empty() or player.entries.back().double == first.back().double))


static func _player(value: Variant, highest: int, played: int, length: int) -> Player:
	if not value is Dictionary:
		return null
	var data: Dictionary = value
	if not _has_exactly(data, PLAYER_FIELDS):
		return null
	var in_range := _is_whole(data["number"], 1, highest) and _is_whole(data["seat"], 1, Party.SEATS) \
			and _is_whole(data["points"], 0, MAX_POINTS)
	if not in_range or not _is_name(data["name"]) or not _is_hash(data["secret_hash"]):
		return null
	var look := _look(data["parts"])
	if look == null or not _are_rewards(data["rewards"], played):
		return null
	if not _are_entries(data["entries"], played, played == length, int(data["points"])):
		return null
	var player := Player.new()
	player.number = int(data["number"])
	player.seat = int(data["seat"])
	player.name = data["name"]
	player.points = int(data["points"])
	player.secret_hash = data["secret_hash"]
	player.look = look
	for entry: String in data["rewards"]:
		player.rewards.append(Reward.of_text(entry))
	for entry: String in data["entries"]:
		player.entries.append(Entry.of_text(entry))
	return player


## Entries' texts, no more than games played, whose stars add up to the points. A double one counts twice and can only
## be the last of a party with every game played.
static func _are_entries(value: Variant, played: int, all_played: bool, points: int) -> bool:
	if not value is Array:
		return false
	var list: Array = value
	if list.size() > played:
		return false
	var sum := 0
	for i in list.size():
		if not list[i] is String:
			return false
		var text: String = list[i]
		if not PartyChecks.is_entry(text):
			return false
		var entry := Entry.of_text(text)
		if entry.double and not (all_played and i == list.size() - 1):
			return false
		sum += entry.stars * (2 if entry.double else 1)
	return sum == points


## A list of rewards' texts, no more of them than games played: a game gives a player one at most.
static func _are_rewards(value: Variant, played: int) -> bool:
	if not value is Array:
		return false
	var list: Array = value
	if list.size() > played:
		return false
	for entry: Variant in list:
		if not entry is String:
			return false
		var text: String = entry
		if not PartyChecks.is_reward(text):
			return false
	return true


## The color has to be there and right; a missing or unknown hat, animal or face falls back (PlayerLook.read), so
## that an older save is read and nothing else of it is lost.
static func _look(value: Variant) -> Look:
	if not value is Dictionary:
		return null
	var data: Dictionary = value
	if not data.has("color") or not data.keys().all(func(key: String) -> bool: return Look.SAVED.has(key)):
		return null
	if not _is_whole(data["color"], 0, Limits.PLAYER_COLORS - 1):
		return null
	var read := PlayerLook.read(int(data["color"]), data.get("hat"), data.get("animal"), data.get("face"))
	return Look.new(read.color, read.hat, read.animal, read.face)


static func _has_exactly(data: Dictionary, fields: Array) -> bool:
	return data.size() == fields.size() and data.has_all(fields)


## A number with no fraction from low to high. JSON reads every number as a float.
static func _is_whole(value: Variant, low: int, high: int) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number: float = value
	return number >= low and number <= high and number == floorf(number)


## Which letters a name may use is the name rules' business; here only its type and length.
static func _is_name(value: Variant) -> bool:
	if not value is String:
		return false
	var text: String = value
	return text.length() <= MAX_NAME_LENGTH


static func _is_hash(value: Variant) -> bool:
	if not value is String:
		return false
	var text: String = value
	if text.is_empty():
		return true
	if text.length() != HASH_LENGTH:
		return false
	for character in text:
		if not HEX_DIGITS.contains(character):
			return false
	return true
