## How a trophy house's prizes and flag move: numbers only. house_paint.gdshader does the same sums on the GPU, with
## these constants as its uniforms (house_paint.gd). A corner's mark is its height over its prize's foot (a flag's
## cloth: its distance from the pole) and one code that says what moves it. A prize's corner also carries its spin: the
## upright axis it turns about (x and z in the mesh) and how far its foot lifts in a hop, packed into 4 bytes.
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

## A prize is pressed to this share of its depth (house_prizes.gd): seen from the front it looks the same, and the
## less deep it is, the less the edges around it hide, which pays for the width its turn takes. It turns as the whole
## prize would and is pressed again, so that from the front it is a real turn.
const DEPTH_KEPT := 0.15
## It is lit as if pressed only this far, so that its sides still shade.
const LIGHT_DEPTH := 0.4
## Of the kept depth, the share that the sideways part of a turn moves a corner by. From the front a turn's depth only
## says what is before what, which any share above 0 keeps.
const TURN_FLAT := 0.4
## Every prize turns this far to each side, like in a shop window: enough to see from the sofa.
const TURN_DEG := 14.0
## The most a prize is drawn turned, in a hop: to here the statues' sides are whole.
const SHOWN_MOST_DEG := 60.0
## One period of that turn, in seconds, from the least to the least plus the spread. Calm.
const TURN_PERIOD_LEAST_S := 5.0
const TURN_PERIOD_SPREAD_S := 3.0
const TURN_PERIOD_PER_COLOR := 0.53
const TURN_PERIOD_PER_PART := 0.236068
const TURN_PHASE_PER_COLOR := 0.83
const TURN_PHASE_PER_PART := 0.145898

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

## A hop: a crouch, a jump with one full turn, and a landing. Long enough to follow the turn.
const HOP_SECONDS := 1.1
## The share of a hop spent crouching before the foot leaves, and the same for the landing.
const HOP_CROUCH := 0.2
## How much of its height the prize loses crouching and landing, and how much it draws in, every way alike, at the top
## of the jump: its foot may rise by that much, and it turns round in the width it rests in.
const HOP_SQUASH := 0.16
const HOP_TUCK := 0.22
const HOP_LAND := 0.12
## The share of the time in the air in which the crouch opens again.
const HOP_SPRING := 0.25
## The most a foot lifts, however much room there is above; also the range of the lift's byte.
const HOP_LIFT_MOST := 0.55
## Seconds from one hop in the street to the next.
const HOP_EVERY_S := 4.0

## Axes lie within this far of the mesh's middle, in x and z: the range of the axis's two 12 bit numbers.
const PIVOT_REACH := 2.56
const PIVOT_STEPS := 4095
const LIFT_STEPS := 255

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
const FLAG_WAVE := 0.13
const FLAG_DEEP := 0.17
const FLAG_HZ := 0.6
const FLAG_WAVES := 0.9
const FLAG_LONG := 0.7


## The id of the prize of a player of this color on the floor standing at `foot`.
static func prize_id(color: int, foot: float) -> int:
	return color * ID_COLOR + roundi((foot - Sizes.BASE_HIGH) / Sizes.PART)


static func code(kind: Kind, id: int, share := 1.0, cup := false) -> float:
	return (GLEAM_STEP if cup else 0) + kind * KIND_STEP + id + clampf(share, 0.0, 1.0) * SHARE_SPAN


static func kind_of(mark: Vector2) -> Kind:
	return (int(mark.y) % GLEAM_STEP / KIND_STEP) as Kind


static func gleams(mark: Vector2) -> bool:
	return int(mark.y) >= GLEAM_STEP


static func id_of(mark: Vector2) -> int:
	return int(mark.y) % KIND_STEP


static func share_of(mark: Vector2) -> float:
	return (mark.y - floorf(mark.y)) / SHARE_SPAN


static func period_s(id: int) -> float:
	return PERIOD_LEAST_S + PERIOD_SPREAD_S * _each(id, PERIOD_PER_COLOR, PERIOD_PER_PART)


## Where in its period a prize is at clock 0, in turns.
static func phase(id: int) -> float:
	return _each(id, PHASE_PER_COLOR, PHASE_PER_PART)


static func turn_period_s(id: int) -> float:
	return TURN_PERIOD_LEAST_S + TURN_PERIOD_SPREAD_S * _each(id, TURN_PERIOD_PER_COLOR, TURN_PERIOD_PER_PART)


static func turn_phase(id: int) -> float:
	return _each(id, TURN_PHASE_PER_COLOR, TURN_PHASE_PER_PART)


## How far the prize has turned about its axis: to and fro, and the hopping one once round in the air.
static func turn_rad(id: int, clock: float, hop := Vector2(NO_PRIZE, 0.0)) -> float:
	var out := deg_to_rad(TURN_DEG) * sin(TAU * (clock / turn_period_s(id) + turn_phase(id)))
	var u := _hop_part(id, clock, hop)
	if u > 0.0:
		out += TAU * smoothstep(0.0, 1.0, _air(u))
	return out


## A hop's turn while the house comes to rest (`ease` 1 is moving, 0 is at rest): the short way, back to 0 or on to the
## whole turn.
static func eased(angle: float, ease: float) -> float:
	return angle * ease if angle < PI else TAU - (TAU - angle) * ease


## The angle a prize is drawn at when it has turned by `angle`. The statues have no back, so from a quarter to three
## quarters of a turn the front half shows again: half a turn less. Their sides have gaps too, near a quarter, so the
## drawn turn stops at SHOWN_MOST_DEG and goes over to the other side from there, in the fastest part of the hop. Cups
## and cars do the same, so that every prize hops alike.
static func shown_rad(angle: float) -> float:
	var most := deg_to_rad(SHOWN_MOST_DEG)
	return clampf(wrapf(angle, -PI / 2.0, PI / 2.0), -most, most)


## A pressed prize's normal after a turn by `angle`.
static func turned_normal(normal: Vector3, angle: float) -> Vector3:
	var across := normal.x
	var back := normal.z * LIGHT_DEPTH
	return Vector3(across * cos(angle) + back * sin(angle), normal.y,
		(back * cos(angle) - across * sin(angle)) / LIGHT_DEPTH).normalized()


## The spin (axis x, axis z, lift) as a corner's 4 bytes: 12 bits each for the axis, 8 for the lift, rounded down.
static func packed(spin: Vector3) -> PackedByteArray:
	var x := _axis_steps(spin.x)
	var z := _axis_steps(spin.y)
	var lift := clampi(floori(spin.z / HOP_LIFT_MOST * LIFT_STEPS), 0, LIFT_STEPS)
	return PackedByteArray([x >> 4, ((x & 15) << 4) | (z >> 8), z & 255, lift])


## (axis x, axis z, lift) of the corner with this number.
static func unpacked(bytes: PackedByteArray, corner: int) -> Vector3:
	var at := corner * 4
	var x := (bytes[at] << 4) | (bytes[at + 1] >> 4)
	var z := ((bytes[at + 1] & 15) << 8) | bytes[at + 2]
	return Vector3((x * 2.0 / PIVOT_STEPS - 1.0) * PIVOT_REACH, (z * 2.0 / PIVOT_STEPS - 1.0) * PIVOT_REACH,
		bytes[at + 3] * HOP_LIFT_MOST / LIFT_STEPS)


## How far a corner with this mark, resting at `at` with this spin, is from there `clock` seconds in. `hop` is (the id
## of the hopping prize, the clock at its start).
static func offset(mark: Vector2, at: Vector3, spin: Vector3, clock: float,
		hop := Vector2(NO_PRIZE, 0.0)) -> Vector3:
	var kind := kind_of(mark)
	if kind == Kind.STILL:
		return Vector3.ZERO
	var id := id_of(mark)
	if kind == Kind.FLAG:
		var far := mark.x / FLAG_LONG
		var wave := TAU * (FLAG_HZ * clock - FLAG_WAVES * far + phase(id))
		return Vector3(0.0, FLAG_WAVE * sin(wave), FLAG_DEEP * cos(wave)) * far
	var u := _hop_part(id, clock, hop)
	var angle := shown_rad(turn_rad(id, clock, hop))
	var wide := 1.0 - (HOP_TUCK * sin(PI * _air(u)) if u > 0.0 else 0.0)
	var across := at.x - spin.x
	var back := (at.z - spin.y) / DEPTH_KEPT
	var out := Vector3(spin.x + wide * (across * cos(angle) + back * sin(angle)) - at.x, 0.0,
		spin.y + wide * DEPTH_KEPT * (back * cos(angle) - TURN_FLAT * across * sin(angle)) - at.z)
	var swing := TAU * (clock / period_s(id) + phase(id))
	if kind == Kind.SWAY:
		out.x += mark.x * SWAY_SLOPE * share_of(mark) * sin(swing)
	else:
		out.y = -mark.x * BOB_SQUASH * (0.5 - 0.5 * cos(swing))
	if u > 0.0:
		out.y += spin.z * sin(PI * _air(u)) - mark.x * _squash(u)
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


# A number from 0 to 1 that differs from prize to prize.
static func _each(id: int, per_color: float, per_part: float) -> float:
	return fposmod((id / ID_COLOR) * per_color + (id % ID_COLOR) * per_part, 1.0)


# How far this prize is into its hop, 0 to 1; -1 when it does not hop.
static func _hop_part(id: int, clock: float, hop: Vector2) -> float:
	var u := (clock - hop.y) / HOP_SECONDS
	return u if int(hop.x) == id and u > 0.0 and u < 1.0 else -1.0


static func _air(u: float) -> float:
	return clampf((u - HOP_CROUCH) / (1.0 - 2.0 * HOP_CROUCH), 0.0, 1.0)


# The share of its height a hopping prize has lost. In the air never less than HOP_TUCK * sin, so that the lift may
# be that much more than the room above.
static func _squash(u: float) -> float:
	if u < HOP_CROUCH:
		return HOP_SQUASH * sin(PI / 2.0 * u / HOP_CROUCH)
	if u > 1.0 - HOP_CROUCH:
		return HOP_LAND * sin(PI * (u - 1.0 + HOP_CROUCH) / HOP_CROUCH)
	var air := _air(u)
	return HOP_SQUASH * (1.0 - smoothstep(0.0, HOP_SPRING, air)) + HOP_TUCK * sin(PI * air)


static func _axis_steps(at: float) -> int:
	return clampi(roundi((at / PIVOT_REACH * 0.5 + 0.5) * PIVOT_STEPS), 0, PIVOT_STEPS)
