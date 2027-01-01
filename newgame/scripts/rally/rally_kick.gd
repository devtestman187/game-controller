## The kick of a hard bump: who is thrown by a hit, how far and for how long, and what the hit costs the one who ran in.
## Each car of a pair is thrown by the other's share of their closing speed, by one formula for both, so nobody has to
## be called the bumper. It moves nobody itself: rally_bump.gd asks for each step's part and keeps the edges.
extends RefCounted

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")

## Float slack when a time is meant to end exactly on a step.
const SLACK_S := 1e-9


## One car's throw: the whole way of it, and how long it has left.
class Throw extends RefCounted:
	var way: Vector2
	var left_s := Rules.KICK_S


## The race's setting (RallySettings.kick_strength): it multiplies the way, both its limits and the speed lost.
var _strength: float
## By car id: the throws under way, and how long until a car may be in a new hit and has its whole speed back.
var _throws: Dictionary[String, Throw] = {}
var _rest_s: Dictionary[String, float] = {}
var _loss_s: Dictionary[String, float] = {}


func _init(strength: float) -> void:
	_strength = strength


## Once a step, before take() and hit().
func pass_time(dt: float, cars: Array[RallyCar]) -> void:
	for id: String in _rest_s.keys():
		_rest_s[id] -= dt
		if _rest_s[id] <= SLACK_S:
			_rest_s.erase(id)
	for car in cars:
		if car.airborne():
			_throws.erase(car.id)
		if _loss_s.has(car.id):
			_loss_s[car.id] -= dt
			if _loss_s[car.id] <= SLACK_S:
				_loss_s.erase(car.id)
				car.hit_scale = 1.0


## The two touch. `away` is the way from a to b along the contact; `from_a` and `from_b` are each one's share of the
## closing speed, by their own driving alone: below 0 for one that drives away from the other.
func hit(a: RallyCar, b: RallyCar, away: Vector2, from_a: float, from_b: float) -> void:
	if _strength <= 0.0 or _rest_s.has(a.id) or _rest_s.has(b.id):
		return
	var gentle := Rules.BUMP_MIN_CLOSING_TILES_PER_S
	var hard := clampf((from_a + from_b - gentle) / (Rules.KICK_FULL_CLOSING_TILES_PER_S - gentle), 0.0, 1.0)
	if hard <= 0.0:
		return
	var by_a := maxf(0.0, from_a)
	var by_b := maxf(0.0, from_b)
	_rest_s[a.id] = Rules.KICK_REST_S
	_rest_s[b.id] = Rules.KICK_REST_S
	_take_hit(b, a, away, hard * by_a / (by_a + by_b))
	_take_hit(a, b, -away, hard * by_b / (by_a + by_b))


func throws(id: String) -> bool:
	return _throws.has(id)


## This step's part of a throw under way: its speed fades evenly to nothing, so what is left goes with the time's square.
func take(dt: float, car: RallyCar) -> Vector2:
	var throw := _throws[car.id]
	var before := throw.left_s / Rules.KICK_S
	throw.left_s -= dt
	if throw.left_s <= SLACK_S:
		throw.left_s = 0.0
		_throws.erase(car.id)
	var after := throw.left_s / Rules.KICK_S
	return throw.way * (before * before - after * after)


# `car` is run into by `other` along `way`, `hard` of a full hit.
func _take_hit(car: RallyCar, other: RallyCar, way: Vector2, hard: float) -> void:
	if hard <= 0.0:
		return
	var ahead := Vector2.from_angle(car.heading)
	var along := way.dot(ahead)
	var loss := lerpf(Rules.KICK_LOSS_SIDE, Rules.KICK_LOSS_BEHIND, along * along)
	other.hit_scale = 1.0 - hard * loss * _strength
	_loss_s[other.id] = Rules.KICK_LOSS_S
	if car.stand_in:
		return
	var tiles := hard * Rules.KICK_TILES * _strength
	if car.speed_scale < 1.0 or car.edges.slowed_by_grass():
		tiles *= Rules.KICK_SLOWED_SHARE
	var right := Vector2(-ahead.y, ahead.x)
	var most_aside := Rules.KICK_MOST_ASIDE_TILES * _strength
	var aside := clampf(way.dot(right) * tiles, -most_aside, most_aside)
	var throw := Throw.new()
	throw.way = ahead * clampf(along * tiles, 0.0, Rules.KICK_MOST_AHEAD_TILES * _strength) + right * aside
	_throws[car.id] = throw
