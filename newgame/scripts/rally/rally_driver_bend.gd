## The computer driver's part of the new drift: it presses toward each big bend a little late, holds the button until a
## little after the bend's end and lets go. How late goes by its strength, spread by half of it, drawn for every press
## and every letting go from random numbers of its own.
extends RefCounted

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Turns := preload("res://scripts/rally/rally_turns.gd")

## How late a strength 0 and a strength 1 driver presses and lets go, in seconds, on average.
const LATE_WEAK_S := 0.45
const LATE_STRONG_S := 0.1
## The hands come off this long before a bend, so that the press is a new one and no tap starts a drift first. A press
## may come before the bend too, but no earlier than EARLIEST_S.
const HANDS_OFF_S := 0.5
const EARLIEST_S := -0.3
## A driver lets go at once when the nose is this far past the road into the bend, or when no drift has started after
## this long: anyone sees that.
const SPUN_RAD := PI / 3.0
const NO_DRIFT_S := 0.7
## Keeps this driver's numbers apart from the other ones made of the same seed.
const SEED_SHIFT := 7919

## True in a step in which this part holds the wheel: its answer is what is held, NONE for hands off.
var busy := false

var _late_s: float
var _rng := RandomNumberGenerator.new()
var _bend: Turns.Turn = null
var _holding := false
var _done_key := ""
var _press_s := 0.0
var _release_s := 0.0
var _past_s := 0.0
var _held_s := 0.0


func _init(strength: float, driver_seed: int) -> void:
	_late_s = lerpf(LATE_WEAK_S, LATE_STRONG_S, strength)
	_rng.seed = driver_seed + SEED_SHIFT


## Forgets the bend it is at: someone else held the wheel, or the car is lost.
func drop() -> void:
	_bend = null
	_holding = false
	busy = false


## What to hold at `progress`.
func steer(car: RallyCar, track: RallyTrack, progress: float, step_s: float) -> Steer.Kind:
	busy = false
	var length := track.length()
	if _bend == null:
		_take_bend(car, progress, length)
		if _bend == null:
			return Steer.Kind.NONE
	var to := fposmod(progress - _bend.start + length / 2.0, length) - length / 2.0
	var key := Steer.Kind.RIGHT if _bend.side > 0.0 else Steer.Kind.LEFT
	if _holding:
		return _keep(car, track, progress, Vector2(to, step_s), key)
	if to >= _bend.length:
		_leave(car)
	elif to >= _press_s * car.speed:
		busy = true
		_holding = true
		_held_s = 0.0
		_past_s = 0.0
		return key
	else:
		busy = true
	return Steer.Kind.NONE


# The first bend that is near or under way and not yet dealt with.
func _take_bend(car: RallyCar, progress: float, length: float) -> void:
	for bend: Turns.Turn in car.new_drift.bends():
		var to := fposmod(progress - bend.start + length / 2.0, length) - length / 2.0
		if to < -HANDS_OFF_S * car.speed or to >= bend.length or _key_of(car, bend) == _done_key:
			continue
		_bend = bend
		_press_s = maxf(EARLIEST_S, _rng.randfn(_late_s, _late_s / 2.0))
		_release_s = maxf(0.0, _rng.randfn(_late_s, _late_s / 2.0))
		return


# One step of the held button. `along` is tiles past the bend's start and the step's seconds.
func _keep(car: RallyCar, track: RallyTrack, progress: float, along: Vector2, key: Steer.Kind) -> Steer.Kind:
	busy = true
	_held_s += along.y
	if along.x >= _bend.length:
		_past_s += along.y
	var road := track.tangent_at(progress)
	var spun := angle_difference(atan2(road.y, road.x), car.heading) * _bend.side > SPUN_RAD
	var none_came := _held_s >= NO_DRIFT_S and not car.new_drift.following()
	if _past_s >= _release_s and along.x >= _bend.length or spun or none_came:
		_leave(car)
		return Steer.Kind.NONE
	return key


func _leave(car: RallyCar) -> void:
	_done_key = _key_of(car, _bend)
	_bend = null
	_holding = false


func _key_of(car: RallyCar, bend: Turns.Turn) -> String:
	return "%d %f" % [car.laps_completed, bend.start]
