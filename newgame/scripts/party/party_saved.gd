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
	var saved := PartySave.from_data(SavedJson.read(path, PartySave.VERSION), rng)
	if saved == null or saved.players.size() > Limits.PARTY_PLAYERS:
		return null
	if saved.kinds.any(func(kind: int) -> bool: return not offered.has(kind)):
		return null
	for player in saved.players:
		player.name = Names.clean(player.name)
		if player.name == "":
			return null
	return saved


static func seats_of(saved: Party) -> Array[SeatPlayer]:
	var seats: Array[SeatPlayer] = []
	for player in saved.players:
		var seat := SeatPlayer.new()
		seat.number = player.number
		seat.seat = player.seat
		seat.secret_hash = player.secret_hash
		seats.append(seat)
	return seats
