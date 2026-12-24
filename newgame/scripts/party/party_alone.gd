## The party of "Play here": the party host with one player on this device, over a server that never listens. Nothing of
## it is saved, and a saved hosted party is left as it is. Every game is the party's Rally for now.
extends "res://scripts/party/party_host.gd"

const Steer := preload("res://scripts/rally/steer.gd")

## The one player: their seat, which is their number too.
const SEAT := 1


## Opens the party with its player in it, their car kept for this device.
func open_alone(player_name: String) -> void:
	open_party()
	party.join(SEAT, SEAT)
	party.player(SEAT).name = player_name
	race.joined(SEAT, SEAT)


## What the player holds, for the next step of the race.
func steer(held: Steer.Kind) -> void:
	race.input(SEAT, Steer.sign_of(held))


func forget_saved() -> void:
	pass


func _write() -> void:
	_save_due = false
