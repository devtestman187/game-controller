## The look of a car that was hit: how far it leans away from the hit, how far it is pressed flat, and the sparks at the
## touch. Only numbers: no nodes, no clock, no files. A later piece draws them from basis_of and the bursts.
extends RefCounted

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

## The lean and the press last this long, in seconds.
const LOOK_S := 0.25
## The fast part at the start of the look, in seconds, so the hit reads at once.
const OUT_S := 0.05
## The first picture's share of the full press and lean (0.4), so the hit already shows on the first picture.
const START_SHARE := 0.4
## The tilt of the car's top at full lean, in degrees.
const TILT_DEG := 20.0
## How far the car is pressed down at full press, as a share of its height (a quarter lower).
const PRESS := 0.25
## How much wider the car gets at full press (12 percent).
const WIDEN := 0.12
## The sparks last this long, in seconds.
const SPARK_S := 0.3
## Most burst pairs at once; the oldest goes first.
const MAX_BURSTS := 6
## Float slack, in seconds, when an age is compared with a limit.
const AGE_SLACK_S := 1e-9


class Look:
	var from_lean: Vector2
	var from_press: float
	var to_lean: Vector2
	var start_s: float


class Burst:
	var a_id: String
	var b_id: String
	var start_s: float


## The hit cars, by id. Empty when nothing shows.
var looks: Dictionary[String, Look] = {}
## The sparks, one per pair of cars.
var bursts: Array[Burst] = []
## The race time of the last picture given to update.
var now_s := 0.0


func update(sim: RallySim, events: Array[RallySimEvent], time_s: float) -> void:
	now_s = time_s
	if sim.race_over():
		looks.clear()
		bursts.clear()
		return
	for event: RallySimEvent in events:
		if event.kind == RallyCar.Event.BUMP:
			_hit_from_event(sim, event)
	_drop_old()


func hit(bumper_id: String, hit_id: String, away: Vector2) -> void:
	var from_lean := away * START_SHARE
	var from_press := START_SHARE
	if _is_live(hit_id):
		from_lean = lean_of(hit_id)
		from_press = press_of(hit_id)
	var look := Look.new()
	look.from_lean = from_lean
	look.from_press = from_press
	look.to_lean = away
	look.start_s = now_s
	looks[hit_id] = look
	_add_burst(bumper_id, hit_id)


## The lean a car that was hit has right now, as (right, ahead) in tiles; zero when it has no look.
func lean_of(id: String) -> Vector2:
	if not looks.has(id):
		return Vector2.ZERO
	var look: Look = looks[id]
	var age := now_s - look.start_s
	if age < OUT_S:
		return look.from_lean.lerp(look.to_lean, _out_share(age))
	return look.to_lean * _back_share(age)


## How far the car is pressed flat right now, 0 to 1; zero when it has no look.
func press_of(id: String) -> float:
	if not looks.has(id):
		return 0.0
	var look: Look = looks[id]
	var age := now_s - look.start_s
	if age < OUT_S:
		return lerpf(look.from_press, 1.0, _out_share(age))
	return _back_share(age)


## The deformation of a hit car in its own space: origin on the road, driving toward -Z, right is +X. A shear, not a
## rotation, so a point on the road stays on the road. Identity when the car has no look.
func basis_of(id: String) -> Basis:
	if not looks.has(id):
		return Basis.IDENTITY
	var p := press_of(id)
	var l := lean_of(id)
	var h := 1.0 - PRESS * p
	var k := tan(deg_to_rad(TILT_DEG)) * h
	return Basis(Vector3(1.0 + WIDEN * p, 0.0, 0.0), Vector3(l.x * k, h, -l.y * k), Vector3(0.0, 0.0, 1.0))


## The direction the hit car leans away from a bump: (right, ahead) in tiles. A hit from the side leans sideways, a
## hit along the length nods along it.
static func away_of(bumper: Vector2, hit_car: Vector2, hit_heading: float) -> Vector2:
	var d := hit_car - bumper
	if d.is_zero_approx():
		return Vector2(1.0, 0.0)
	var ahead := d.dot(Vector2(cos(hit_heading), sin(hit_heading)))
	var right := d.dot(Vector2(-sin(hit_heading), cos(hit_heading)))
	if absf(ahead) > absf(right):
		return Vector2(0.0, signf(ahead))
	return Vector2(signf(right), 0.0)


func _hit_from_event(sim: RallySim, event: RallySimEvent) -> void:
	var bumper: RallyCar = sim.cars[event.id]
	var hit_car: RallyCar = sim.cars[event.other_id]
	var away := away_of(Vector2(bumper.x, bumper.y), Vector2(hit_car.x, hit_car.y), hit_car.heading)
	hit(event.id, event.other_id, away)


## True while a car's look is still running, so a new hit takes over from where the look is now.
func _is_live(id: String) -> bool:
	return looks.has(id) and now_s - looks[id].start_s < LOOK_S - AGE_SLACK_S


func _add_burst(a_id: String, b_id: String) -> void:
	for burst: Burst in bursts:
		if (burst.a_id == a_id and burst.b_id == b_id) or (burst.a_id == b_id and burst.b_id == a_id):
			burst.start_s = now_s
			return
	var new_burst := Burst.new()
	new_burst.a_id = a_id
	new_burst.b_id = b_id
	new_burst.start_s = now_s
	bursts.append(new_burst)
	if bursts.size() > MAX_BURSTS:
		bursts.remove_at(0)


func _drop_old() -> void:
	for id: String in looks.keys():
		if now_s - looks[id].start_s >= LOOK_S - AGE_SLACK_S:
			looks.erase(id)
	for i in range(bursts.size() - 1, -1, -1):
		if now_s - bursts[i].start_s >= SPARK_S - AGE_SLACK_S:
			bursts.remove_at(i)


## The fast part of the look: ease out from the first picture to full press, over OUT_S.
func _out_share(age: float) -> float:
	var left := 1.0 - age / OUT_S
	return 1.0 - left * left


## The slow part: 1 at the end of the fast part, back to 0 at LOOK_S, eased.
func _back_share(age: float) -> float:
	return 1.0 - smoothstep(0.0, 1.0, (age - OUT_S) / (LOOK_S - OUT_S))
