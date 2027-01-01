## The party of "Play here": the party host with one player on this device, over a server that never listens. Nothing of
## it is saved (the player's name and look are the device's own files), and a saved hosted party is left as it is. The
## Rally and the Shape Race take turns.
extends "res://scripts/party/party_host.gd"

const JoinParty := preload("res://scripts/join/join_party.gd")
const Names := preload("res://scripts/party/party_names.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const PartyShape := preload("res://scripts/party/party_shape.gd")
const Result := preload("res://scripts/party/party_result.gd")

## The one player: their seat, which is their number too.
const SEAT := 1

## The page's own Shape Race while it is on the screen, for the play stats; set by the page, only read.
var shape_scene: Node


## Opens the party with its player in it, their car kept for this device.
func open_alone(player_name: String) -> void:
	open_party()
	party.join(SEAT, SEAT)
	rename(player_name)
	var kept := JoinParty.saved_look()
	if kept != null:
		party.wish(SEAT, kept.own_look())
	race.joined(SEAT, SEAT)


## The one player, as the party knows them.
func me() -> Player:
	return party.player(SEAT)


## "" for a player with no name, who is then "Player 1".
func rename(player_name: String) -> void:
	me().name = player_name if player_name != "" else Names.nameless(SEAT)


## Puts the picked toy into the party and keeps it as this device's; nothing is sent. The keeping's result, or
## ERR_INVALID_PARAMETER for a pick the party refuses, which is not kept.
func pick_look(color: int, hat: String, animal := "", face := PlayerLook.FACES[0]) -> Error:
	if not party.wish(SEAT, PlayerLook.new(color, hat, animal, face)):
		return ERR_INVALID_PARAMETER
	return JoinParty.new().wish(color, hat, Callable(), animal, face)


## What the player holds, for the next step of the race.
func steer(held: Steer.Kind) -> void:
	race.input(SEAT, Steer.sign_of(held))


## The puzzle was finished in time, or not, and its ending still shows: it counts if the party leaves it there.
func shape_decided(finished: bool, puzzle: String) -> void:
	party.ending = PartyShape.result(SEAT, finished, puzzle)


## The Shape Race is over, its ending too.
func shape_done(finished: bool, puzzle: String) -> void:
	party.game_done(PartyShape.result(SEAT, finished, puzzle))
	_follow_party()


## Alone every kind can be played: a page plays what the host has no game for.
func _offered() -> Array[int]:
	return Kinds.offered(false)


## Alone the Shape Race is the page's own, with its deal.
func _page_played() -> Array[int]:
	return [Result.Game.SHAPE_RACE]


func forget_saved() -> void:
	pass


func _write() -> void:
	_save_due = false
