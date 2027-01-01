## One game's own numbers for one round. The recorder makes one as a game starts and feeds it; a game's counter
## extends this one, and record_round.gd names it. Keys are StatList's: others are dropped. It only reads the host.
extends RefCounted

const PartyHost := preload("res://scripts/party/party_host.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const ShapeEvent := preload("res://scripts/shape/shape_event.gd")

## The round's own numbers.
var round_values: Dictionary[String, Variant] = {}
## By player number, each player's numbers without "player".
var each: Dictionary[int, Dictionary] = {}


## Once. `numbers`: the players' numbers in party order, which is the order of a Shape Race match's hands.
func begin(_host: PartyHost, _numbers: PackedInt32Array) -> void:
	pass


## Every picture in which the game runs and is not paused. host.race.session (its sim.cars; host.race.car_of(number))
## or host.shape.game_match (boards, hand_of(index)) may be null.
func step(_host: PartyHost, _delta_ms: int) -> void:
	pass


## What happened in one picture's rule steps of a Rally.
func rally_events(_events: Array[RallySimEvent]) -> void:
	pass


## What happened in one picture of a Shape Race; `sides[i]` is the side of events[i], -1 for the clock.
func shape_events(_events: Array[ShapeEvent], _sides: PackedInt32Array) -> void:
	pass


## The round is over or left: fill round_values and each. The race or match is already gone after a skip.
func finish(_host: PartyHost) -> void:
	pass
