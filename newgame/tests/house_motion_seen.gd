## What house_paint.gdshader makes of a corner's mark and spin, in GDScript, so that tests can work out where a prize or
## a flag is seen without drawing it. The same sums as the shader's: who changes one changes the other.
extends "res://scripts/house/house_motion.gd"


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


## (axis x, axis z, lift) of the corner with this number: what packed() made 4 bytes of.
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
