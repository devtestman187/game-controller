## The party of "Play here": the party host with one player on this device, over a server that never listens. Nothing of
## it is saved, and a saved hosted party is left as it is. The Rally and the Shape Race take turns.
extends "res://scripts/party/party_host.gd"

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
	party.join(SEAT, SEAT)
	party.player(SEAT).name = player_name
	race.joined(SEAT, SEAT)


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
