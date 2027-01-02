## The new drift of one car (the "Drift" setting's "New"): which bend the held button belongs to, whether the car
## follows the road, what that pays and what turning costs. The car hands in its place along the road and keeps its own
## state; every time here runs on the steps handed in.
extends RefCounted

const Turns := preload("res://scripts/rally/rally_turns.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const CarEdges := preload("res://scripts/rally/rally_car_edges.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const SLACK_S := 1e-6

## AFTER: the drift is over and the button, still held, only keeps the car on the road.
enum Phase { NONE, DRIFT, AFTER }

var _turns: Array[Turns.Turn]
## The race's speed setting; today's hold time is divided by it.
var _setting: float
var _phase := Phase.NONE
# The bend the held button belongs to, and the one that has paid and is not yet left behind.
var _bend: Turns.Turn = null
var _paid_bend: Turns.Turn = null
var _used := false
var _held_s := 0.0
var _after_left_s := 0.0
var _lock_left_s := 0.0
var _lean_left_s := 0.0
var _pay_left_s := 0.0
var _pay := 1.0
# How long a pay of this step lasts.
var _pay_s := Rules.NEW_PAY_S
# Heading of the bend already turned when the drift started, and the share of it turned by now.
var _missed := 0.0
var _charge := 0.0
var _ready := false
var _share := 1.0
var _turned: Array[float] = []


func _init(turns: Array[Turns.Turn], speed_setting: float) -> void:
	_turns = turns
	_setting = speed_setting


func drifting() -> bool:
	return _phase == Phase.DRIFT


## True while the held button keeps the car on the road: in a drift and for a moment after it.
func following() -> bool:
	return _phase != Phase.NONE


## The bends of the track, for the computer driver: a player sees them on the road.
func bends() -> Array[Turns.Turn]:
	return _turns


## Seconds a paid drift's extra speed still lasts.
func pay_left_s() -> float:
	return _pay_left_s if _pay_left_s > SLACK_S else 0.0


## 1 in a drift, 2 once letting go would pay.
func tier() -> int:
	return 2 if _ready else 1


## The share of the bend that is done.
func charge() -> float:
	return _charge


## What the speed is multiplied by for a paid drift; 1 when none runs.
func pay_factor() -> float:
	return _pay if _pay_left_s > SLACK_S else 1.0


## The share of the speed that turning and leaning on a wall leave.
func speed_share() -> float:
	return minf(_share, Rules.NEW_LEAN_SPEED_SHARE if _lean_left_s > SLACK_S else 1.0)


## `charge_factor` above 1 (the back half of the field) makes a pay last longer.
func tick(dt: float, charge_factor: float) -> void:
	_pay_s = Rules.NEW_PAY_S * charge_factor
	_pay_left_s = maxf(0.0, _pay_left_s - dt)
	_lock_left_s = maxf(0.0, _lock_left_s - dt)
	_lean_left_s = maxf(0.0, _lean_left_s - dt)


## The steer changed to `side` (0 for none) at `here`: a drift ends, paid if letting go pays, and a new hold looks for its bend. True when it paid.
func press(side: float, here: float, length: float, speed: float) -> bool:
	var paid := drifting() and _pays(here, length)
	if paid:
		_start_pay()
	_phase = Phase.NONE
	_used = false
	_held_s = 0.0
	_bend = _bend_for(side, here, length, speed)
	return paid


## One step of the held button outside a drift. True when the drift starts with it. `today_s` is today's hold time at
## speed setting 1; `fast` is false for a car too slow to drift.
func hold(dt: float, today_s: float, here: float, length: float, fast: bool) -> bool:
	_held_s += dt
	if _used or _bend == null or not fast or _lock_left_s > SLACK_S or _held_s < today_s / _setting - SLACK_S:
		return false
	if _past_end(here, length) >= 0.0:
		return false
	_used = true
	_phase = Phase.DRIFT
	var at := fposmod(here - _bend.start, length)
	_missed = _bend.done_at(at) if at <= _bend.length else 0.0
	_ready = false
	look(here, length)
	return true


## Brings the charge and "letting go would pay" up to where the car is.
func look(here: float, length: float) -> void:
	if not drifting():
		return
	var at := fposmod(here - _bend.start, length)
	_charge = _bend.done_at(at) / _bend.angle if at <= _bend.length else 0.0
	_ready = _ready or _pays(here, length)


## The heading of a car that follows the road: the road's at its place, pulled gently toward the middle, turning by
## `most` at the most.
static func follow_heading(pose: CarEdges.Pose, track: RallyTrack, speed: float, most: float) -> float:
	var along := track.tangent_at(track.nearest_progress(pose.x, pose.y))
	var pull := clampf(track.lateral_offset(pose.x, pose.y), -Rules.NEW_PULL_TILES_PER_S, Rules.NEW_PULL_TILES_PER_S)
	var target := atan2(along.y, along.x) - asin(pull / maxf(speed, Rules.NEW_PULL_TILES_PER_S))
	return pose.heading + clampf(angle_difference(pose.heading, target), -most, most)


## After the car moved: a drift at its bend's end pays by itself, and the time after it runs. True when it paid.
func after_move(dt: float, here: float, length: float) -> bool:
	if _paid_bend != null:
		var at := fposmod(here - _paid_bend.start, length)
		if at > _paid_bend.length and length - at > Rules.NEW_PRESS_LATE_S:
			_paid_bend = null
	if drifting() and _past_end(here, length) >= 0.0:
		_start_pay()
		_phase = Phase.AFTER
		_after_left_s = Rules.NEW_AFTER_END_S
		return true
	if _phase == Phase.AFTER:
		_after_left_s -= dt
		if _after_left_s <= SLACK_S:
			_phase = Phase.NONE
	return false


## Gravel, a wall hit or a take-off: the drift ends unpaid, and none starts for a moment.
func broken() -> void:
	_phase = Phase.NONE
	_lock_left_s = Rules.NEW_LOCK_S


## The button is held while the car touches a wall.
func leaned() -> void:
	_lean_left_s = Rules.NEW_LEAN_S


## How fast the car really turned, averaged, sets the share of the speed it keeps.
func note_turning(dt: float, turned: float, speed: float) -> void:
	_turned.append(turned)
	while _turned.size() > int(round(Rules.NEW_TURN_AVERAGE_S / dt)):
		_turned.pop_front()
	var sum := 0.0
	for one in _turned:
		sum += one
	var rate := absf(sum) / Rules.NEW_TURN_AVERAGE_S
	var full := clampf(rate * Rules.NEW_FULL_LOSS_RADIUS_TILES / maxf(speed, 1.0), 0.0, 1.0)
	var least := Rules.NEW_DRIFT_SPEED_SHARE if following() else Rules.NEW_TURN_SPEED_SHARE
	var target := 1.0 - (1.0 - least) * full
	var span := 1.0 - Rules.NEW_TURN_SPEED_SHARE
	if target < _share:
		_share = maxf(target, _share - span / Rules.NEW_TURN_FALL_S * dt)
	else:
		_share = minf(target, _share + span / Rules.NEW_TURN_BACK_S * dt)


# Would letting go now pay: at most a little of the bend left to turn.
func _pays(here: float, length: float) -> bool:
	if _past_end(here, length) >= 0.0:
		return true
	var at := fposmod(here - _bend.start, length)
	return at <= _bend.length and _bend.angle - _bend.done_at(at) <= deg_to_rad(Rules.NEW_PAY_LEFT_DEG)


# Tiles past the bend's end, or -1 before it.
func _past_end(here: float, length: float) -> float:
	var at := fposmod(here - _bend.start, length)
	if at <= _bend.length or at > (length + _bend.length) / 2.0:
		return -1.0
	return at - _bend.length


func _start_pay() -> void:
	var missed := clampf(_missed / _bend.angle, 0.0, 1.0)
	_pay = 1.0 + (Rules.NEW_PAY_FACTOR - 1.0) * (1.0 - Rules.NEW_PAY_LATE_LOSS * missed)
	_pay_left_s = _pay_s
	_paid_bend = _bend


# The bend on that side that a press here belongs to: in its first moments, or just before it.
func _bend_for(side: float, here: float, length: float, speed: float) -> Turns.Turn:
	for bend in _turns:
		if bend.side != side or bend == _paid_bend:
			continue
		var past_start := fposmod(here - bend.start, length)
		if past_start <= bend.length:
			if past_start <= Rules.NEW_PRESS_LATE_S * speed:
				return bend
		elif length - past_start <= Rules.NEW_PRESS_EARLY_S * speed:
			return bend
	return null
