## The life in one driver's pose: how far they are tipped and dipped just now, as pure numbers.
extends RefCounted

const DriverState := preload("res://scripts/race/race_driver_state.gd")
const Reaction := preload("res://scripts/race/race_reaction.gd")

## A few degrees: enough to read from a sofa, little enough to stay in the room the framing leaves around a driver.
const LEAN_DEG := 6.0
const NOD_DEG := 8.0
const WOBBLE_DEG := 6.0
## Bounces go down from the seat and back, in the car's units: the winner's hand has no room above it.
const GAIN_DIP := 0.12
const WIN_DIP := 0.15
## The wobble swings there and back twice while its reaction shows; a gain bounces twice.
const WOBBLE_SWING_S := Reaction.BUMPED_S / 2.0
const GAIN_BOUNCE_S := Reaction.GAIN_S / 2.0
const WIN_BOUNCE_S := 0.6
## The most a driver turns or moves in a second, a little over the fastest move above: where one reaction takes over in
## the middle of another's move, the driver glides to the new one.
const TURN_DEG_PER_S := 120.0
const LIFT_PER_S := 1.5

## Sideways tip, positive to the car's right.
var roll_rad := 0.0
## Positive is a nod toward the car's front.
var pitch_rad := 0.0
## Up from the seat, in the car's units.
var lift := 0.0
## Set by the view that has put a driver where these numbers say, and cleared as soon as one of them changes.
var shown := false


## Goes on toward where `state` has the driver, `delta_s` after the last picture.
func follow(state: DriverState, delta_s: float) -> void:
	# At rest and showing nothing: there is nowhere to go.
	if state.kind == DriverState.Kind.PLAIN and roll_rad == 0.0 and pitch_rad == 0.0 and lift == 0.0:
		return
	var step_rad := deg_to_rad(TURN_DEG_PER_S) * delta_s
	var roll := move_toward(roll_rad, _roll_rad_of(state), step_rad)
	var pitch := move_toward(pitch_rad, _pitch_rad_of(state), step_rad)
	var up := move_toward(lift, _lift_of(state), LIFT_PER_S * delta_s)
	if roll != roll_rad or pitch != pitch_rad or up != lift:
		roll_rad = roll
		pitch_rad = pitch
		lift = up
		shown = false


## The tip as a turn in the car's space, where the car drives toward -Z and its right is +X.
func tip() -> Basis:
	return Basis(Vector3.BACK, -roll_rad) * Basis(Vector3.RIGHT, -pitch_rad)


static func _roll_rad_of(state: DriverState) -> float:
	match state.kind:
		DriverState.Kind.TURN:
			return deg_to_rad(LEAN_DEG) * state.side * smoothstep(0.0, 1.0, state.turn)
		DriverState.Kind.BUMPED:
			# The swell brings the swings out of rest and back to it.
			var swell := sin(PI * minf(state.since_s / Reaction.BUMPED_S, 1.0))
			return deg_to_rad(WOBBLE_DEG) * swell * sin(TAU * state.since_s / WOBBLE_SWING_S)
	return 0.0


static func _pitch_rad_of(state: DriverState) -> float:
	if state.kind != DriverState.Kind.BUMP:
		return 0.0
	return deg_to_rad(NOD_DEG) * _once(minf(state.since_s / Reaction.BUMP_S, 1.0))


static func _lift_of(state: DriverState) -> float:
	match state.kind:
		DriverState.Kind.GAIN:
			return -GAIN_DIP * _once(minf(state.since_s, Reaction.GAIN_S) / GAIN_BOUNCE_S)
		DriverState.Kind.WIN:
			return -WIN_DIP * _once(state.since_s / WIN_BOUNCE_S)
	return 0.0


# Out from rest to 1 and back for each whole step of `share`, leaving and arriving gently.
static func _once(share: float) -> float:
	return pow(sin(PI * share), 2.0)
