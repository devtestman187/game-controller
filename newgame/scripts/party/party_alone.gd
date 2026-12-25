## The party of "Play here": the party host with one player on this device, over a server that never listens. Nothing of
## it is saved (the player's name and look are the device's own files), and a saved hosted party is left as it is. The
## Rally and the Shape Race take turns.
extends "res://scripts/party/party_host.gd"

const JoinParty := preload("res://scripts/join/join_party.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const PartyShape := preload("res://scripts/party/party_shape.gd")

## The one player: their seat, which is their number too.
const SEAT := 1


## Opens the party with its player in it, their car kept for this device.
func open_alone(player_name: String) -> void:
	open_party()
	# The party puts a first one by chance at Start.
	var both: Array[int] = [Result.Game.RALLY, Result.Game.SHAPE_RACE]
	party.kinds = both
	# "Play here" has no town yet, and the moment is played in one: no empty page in its place.
	party.reward_length_ms = 0
	party.join(SEAT, SEAT)
	rename(player_name)
	var kept := JoinParty.saved_look()
	if kept != null:
		party.wish(SEAT, kept.color, kept.hat)
	race.joined(SEAT, SEAT)


## The one player, as the party knows them.
func me() -> Player:
	return party.player(SEAT)


func rename(player_name: String) -> void:
	me().name = player_name


## Puts the picked toy into the party and keeps it as this device's; nothing is sent. The keeping's result, or
## ERR_INVALID_PARAMETER for a pick the party refuses, which is not kept.
func pick_look(color: int, hat: String) -> Error:
	if not party.wish(SEAT, color, hat):
		return ERR_INVALID_PARAMETER
	return JoinParty.new().wish(color, hat, Callable())


## What the player holds, for the next step of the race.
func steer(held: Steer.Kind) -> void:
	race.input(SEAT, Steer.sign_of(held))


## The Shape Race is over: the puzzle was finished in time, or not.
func shape_done(finished: bool, puzzle: String) -> void:
	party.game_done(PartyShape.result(SEAT, finished, puzzle))
	_follow_party()


func forget_saved() -> void:
	pass


func _write() -> void:
	_save_due = false
