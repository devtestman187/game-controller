## How a trophy house's prizes and flag move: numbers only. house_paint.gdshader does the same sums on the GPU, with
## these constants as its uniforms (house_paint.gd). A corner's mark is its height over its prize's foot (a flag's
## cloth: its distance from the pole) and one code that says what moves it.
extends RefCounted

const Sizes := preload("res://scripts/house/house_sizes.gd")

## What moves a corner. STILL must be 0: corners nobody marked have the mark (0, 0).
enum Kind { STILL, SWAY, BOB, FLAG }

## The code is gleam * GLEAM_STEP + kind * KIND_STEP + id + share * SHARE_SPAN. The id is color * ID_COLOR + the parts
## under the prize's floor (at most 8 floors of 5), so it names one prize in the whole street.
const ID_COLOR := 64
const KIND_STEP := 1000
const GLEAM_STEP := 4000
## Below 1, so that rounding never carries a full share into the next id.
const SHARE_SPAN := 0.9
const NO_PRIZE := -1

## The sway leans the prize sideways without lifting its foot: this much per unit of height at the most, tan 2.5 deg.
const SWAY_SLOPE := 0.043661
## A prize whose room holds less than this share of the sway bobs instead, so that it moves too.
const SWAY_LEAST_SHARE := 0.5
## A bob only ever lowers: this share of the height, so that no top comes nearer the floor above.
const BOB_SQUASH := 0.03
## One period of sway or bob, in seconds: from the least to the least plus the spread. Calm.
const PERIOD_LEAST_S := 3.2
const PERIOD_SPREAD_S := 1.6
## Irrational-like steps per color and per part, so that no two neighbors are in step.
const PERIOD_PER_COLOR := 0.37
const PERIOD_PER_PART := 0.618034
const PHASE_PER_COLOR := 0.71
const PHASE_PER_PART := 0.381966
## A hop: a crouch, and while crouched the foot leaves the floor. The lift never passes the crouch of a prize at least
## HOP_LIFT / HOP_SQUASH high, so the top stays under where it rests.
const HOP_SECONDS := 0.7
const HOP_SQUASH := 0.14
const HOP_LIFT := 0.1
## The share of a hop spent crouching before the foot leaves, and the same after it lands.
const HOP_CROUCH := 0.25
## Seconds from one hop in the street to the next.
const HOP_EVERY_S := 4.0
## A light band crosses each cup once in GLEAM_EVERY_S, in GLEAM_SECONDS. It runs along x + GLEAM_SLANT * height,
## from -GLEAM_REACH to GLEAM_REACH, GLEAM_WIDE to each side of its middle.
const GLEAM_EVERY_S := 7.0
const GLEAM_SECONDS := 1.1
const GLEAM_SLANT := 0.6
const GLEAM_REACH := 3.0
const GLEAM_WIDE := 0.5
## How far the band lifts the paint toward white at its middle.
const GLEAM_STRENGTH := 0.75
## The flag's cloth: how far its free end waves up and down and to and fro, how often, and how many waves it holds.
const FLAG_WAVE := 0.09
const FLAG_DEEP := 0.12
const FLAG_HZ := 0.6
const FLAG_WAVES := 0.9
const FLAG_LONG := 0.7


## The id of the prize of a player of this color on the floor standing at `foot`.
static func prize_id(color: int, foot: float) -> int:
	return color * ID_COLOR + roundi((foot - Sizes.BASE_HIGH) / Sizes.PART)


static func code(kind: Kind, id: int, share := 1.0, cup := false) -> float:
	return (GLEAM_STEP if cup else 0) +kind * KIND_STEP + id + clampf(share, 0.0, 1.0) * SHARE_SPAN


static func kind_of(mark: Vector2) -> Kind:
	return (int(mark.y) % GLEAM_STEP / KIND_STEP) as Kind


static func gleams(mark: Vector2) -> bool:
	return int(mark.y) >= GLEAM_STEP


static func id_of(mark: Vector2) -> int:
	return int(mark.y) % KIND_STEP


static func share_of(mark: Vector2) -> float:
	return (mark.y - floorf(mark.y)) / SHARE_SPAN


static func period_s(id: int) -> float:
	return PERIOD_LEAST_S + PERIOD_SPREAD_S * _turn(id, PERIOD_PER_COLOR, PERIOD_PER_PART)


## Where in its period a prize is at clock 0, in turns.
static func phase(id: int) -> float:
	return _turn(id, PHASE_PER_COLOR, PHASE_PER_PART)


## How far a corner with this mark is from where it rests, `clock` seconds in. `hop` is (the id of the hopping prize,
## the clock at its start).
static func offset(mark: Vector2, clock: float, hop := Vector2(NO_PRIZE, 0.0)) -> Vector3:
	var kind := kind_of(mark)
	if kind == Kind.STILL:
		return Vector3.ZERO
	var id := id_of(mark)
	if kind == Kind.FLAG:
		var far := mark.x / FLAG_LONG
		var wave := TAU * (FLAG_HZ * clock - FLAG_WAVES * far + phase(id))
		return Vector3(0.0, FLAG_WAVE * sin(wave), FLAG_DEEP * cos(wave)) * far
	var at := TAU * (clock / period_s(id) + phase(id))
	var out := Vector3.ZERO
	if kind == Kind.SWAY:
		out.x = mark.x * SWAY_SLOPE * share_of(mark) * sin(at)
	else:
		out.y = -mark.x * BOB_SQUASH * (0.5 - 0.5 * cos(at))
	var u := (clock - hop.y) / HOP_SECONDS
	if int(hop.x) == id and u > 0.0 and u < 1.0:
		var air := clampf((u - HOP_CROUCH) / (1.0 - 2.0 * HOP_CROUCH), 0.0, 1.0)
		out.y += HOP_LIFT * sin(PI * air) - mark.x * HOP_SQUASH * sin(PI * u)
	return out


## How bright the gleam is on a corner at x with this mark, 0 to 1.
static func gleam(mark: Vector2, x: float, clock: float) -> float:
	if not gleams(mark):
		return 0.0
	var since := fposmod(clock / GLEAM_EVERY_S + phase(id_of(mark)), 1.0) * GLEAM_EVERY_S
	if since >= GLEAM_SECONDS:
		return 0.0
	var middle := lerpf(-GLEAM_REACH, GLEAM_REACH, since / GLEAM_SECONDS)
	return maxf(0.0, 1.0 - absf(x + GLEAM_SLANT * mark.x - middle) / GLEAM_WIDE)


static func _turn(id: int, per_color: float, per_part: float) -> float:
	return fposmod((id / ID_COLOR) * per_color + (id % ID_COLOR) * per_part, 1.0)
