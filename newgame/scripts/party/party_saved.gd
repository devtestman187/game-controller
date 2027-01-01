## A saved party as a host takes it back: read from its file and refused where this host could not go on with it, and
## the seats its phones come back to.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")
const PartySave := preload("res://scripts/party/party_save.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const Names := preload("res://scripts/party/party_names.gd")
const SeatPlayer := preload("res://scripts/join/seat_player.gd")
const Limits := preload("res://scripts/limits.gd")


## The saved party, or null. A name the rules refuse refuses it all, and so do more players than a party seats and a
## game this host cannot run (`offered`): the reader takes both, but this host would stand in such a game with nothing
## to play.
static func read(path: String, rng: RandomNumberGenerator, offered: Array[int]) -> Party:
	var saved := PartySave.from_data(_data(path), rng)
	if saved == null or saved.players.size() > Limits.PARTY_PLAYERS:
		return null
	if saved.kinds.any(func(kind: int) -> bool: return not offered.has(kind)):
		return null
	for player in saved.players:
		player.name = Names.clean(player.name)
		if player.name == "":
			return null
	return saved


## What the file holds, of today's version or of the one before the seed; empty when it holds neither whole. Each
## version is believed with its own fields only.
static func _data(path: String) -> Dictionary:
	var files := SavedJson.read_both(path)
	for version: int in [PartySave.VERSION, PartySave.NO_ANIMAL_VERSION]:
		var seeded := SavedJson.of_version(files, version)
		if not seeded.is_empty():
			return seeded if seeded.has(PartySave.SEED_KEY) else {}
	var data := SavedJson.of_version(files, PartySave.UNSEEDED_VERSION)
	return {} if data.has(PartySave.SEED_KEY) else data


static func seats_of(saved: Party) -> Array[SeatPlayer]:
	var seats: Array[SeatPlayer] = []
	for player in saved.players:
		var seat := SeatPlayer.new()
		seat.number = player.number
		seat.seat = player.seat
		seat.secret_hash = player.secret_hash
		seats.append(seat)
	return seats
