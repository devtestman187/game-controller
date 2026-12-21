## The loop road and everything that moves on it, as plain functions of the scene time. The loop is a rounded
## rectangle, driven clockwise as seen from above; s is the distance along its centerline, from the left end of the
## far straight. A sideways offset above 0 is toward the town in the middle.
extends RefCounted

const HALF_X := 24.0
const HALF_Z := 12.0
const CORNER := 8.0
const ROAD_HALF := 3.2
const LANE := 1.55
const STRAIGHT_X := 2.0 * (HALF_X - CORNER)
const STRAIGHT_Z := 2.0 * (HALF_Z - CORNER)
const ARC := CORNER * PI / 2.0
const LAP := 2.0 * (STRAIGHT_X + STRAIGHT_Z) + 4.0 * ARC
const NEAR_START := STRAIGHT_X + STRAIGHT_Z + 2.0 * ARC

const FINISH := 3.0
const RAMP_LENGTH := 3.0
const RAMP_HEIGHT := 0.8
const JUMP_LENGTH := 10.0
const JUMP_RISE := 2.2
## One ramp on each long straight, each over half the road: side -1 is the outer lane, 1 the inner lane.
const RAMPS: Array[Dictionary] = [
	{"at": 8.0, "side": -1.0},
	{"at": NEAR_START + 8.0, "side": 1.0},
]

const CARS := 8
const SEED := 2026
## Units a second for the outer and the inner lane. Cars in one lane only surge a little around the lane's speed, so
## they never drive into each other.
const SPEEDS: Array[float] = [14.0, 12.5]
const SURGE := 3.0
const WOBBLE := 0.25


## {"pos": Vector3 on the ground, "forward": Vector3, "inward": Vector3}
static func at(s: float, lateral := 0.0) -> Dictionary:
	var d := fposmod(s, LAP)
	var x := HALF_X - CORNER
	var z := HALF_Z - CORNER
	var parts := [
		[STRAIGHT_X, Vector3(-x, 0, -HALF_Z), 0.0],
		[ARC, Vector3(x, 0, -z), -PI / 2.0],
		[STRAIGHT_Z, Vector3(HALF_X, 0, -z), PI / 2.0],
		[ARC, Vector3(x, 0, z), 0.0],
		[STRAIGHT_X, Vector3(x, 0, HALF_Z), PI],
		[ARC, Vector3(-x, 0, z), PI / 2.0],
		[STRAIGHT_Z, Vector3(-HALF_X, 0, z), -PI / 2.0],
		[ARC, Vector3(-x, 0, -z), PI],
	]
	var i := 0
	while i < parts.size() - 1 and d > parts[i][0]:
		d -= parts[i][0]
		i += 1
	var pos: Vector3 = parts[i][1]
	var angle: float = parts[i][2]
	var forward: Vector3
	if i % 2 == 0:
		# A straight: the angle is its heading.
		forward = Vector3(cos(angle), 0, sin(angle))
		pos += forward * d
	else:
		# A corner: the angle is where the arc starts, seen from its center.
		angle += d / CORNER
		pos += Vector3(cos(angle), 0, sin(angle)) * CORNER
		forward = Vector3(-sin(angle), 0, cos(angle))
	var inward := Vector3(-forward.z, 0, forward.x)
	return {"pos": pos + inward * lateral, "forward": forward, "inward": inward}


## Seeded start places and rhythms, one per car. Even cars drive the outer lane.
static func drivers() -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var out: Array[Dictionary] = []
	for i in CARS:
		var lane := i % 2
		out.append({
			"lane": lane,
			"start": LAP * (i / 2) / (CARS / 2.0) + lane * 6.0 + rng.randf_range(-1.0, 1.0),
			"surge_rate": rng.randf_range(0.35, 0.6),
			"surge_phase": rng.randf_range(0.0, TAU),
			"wobble_rate": rng.randf_range(0.7, 1.4),
			"wobble_phase": rng.randf_range(0.0, TAU),
		})
	return out


## Where a car is: s (not wrapped, so it counts laps), lateral, height, pitch and whether it is in a jump.
static func car(driver: Dictionary, t: float) -> Dictionary:
	var side := -1.0 if driver.lane == 0 else 1.0
	var s: float = driver.start + SPEEDS[driver.lane] * t + SURGE * sin(driver.surge_rate * t + driver.surge_phase)
	var lateral: float = side * LANE + WOBBLE * sin(driver.wobble_rate * t + driver.wobble_phase)
	var height := 0.0
	var pitch := 0.0
	var airborne := false
	var d := fposmod(s, LAP)
	for ramp in RAMPS:
		if ramp.side != side:
			continue
		var up: float = (d - ramp.at) / RAMP_LENGTH
		var over: float = (d - ramp.at - RAMP_LENGTH) / JUMP_LENGTH
		if up >= 0.0 and up <= 1.0:
			height = RAMP_HEIGHT * up
			pitch = atan(RAMP_HEIGHT / RAMP_LENGTH)
		elif over > 0.0 and over < 1.0:
			airborne = true
			height = RAMP_HEIGHT * (1.0 - over) + 4.0 * JUMP_RISE * over * (1.0 - over)
			pitch = atan((4.0 * JUMP_RISE * (1.0 - 2.0 * over) - RAMP_HEIGHT) / JUMP_LENGTH)
	return {"s": s, "lateral": lateral, "height": height, "pitch": pitch, "airborne": airborne,
		"lean": 0.07 * cos(driver.wobble_rate * t + driver.wobble_phase)}


## The rabbit hops across the far straight under the first ramp's jump, and rests at each side.
static func rabbit(t: float) -> Dictionary:
	var phase := fposmod(t, 10.0)
	var going := 1.0 if phase < 5.0 else -1.0
	var moved := clampf((fposmod(phase, 5.0) - 1.0) / 3.0, 0.0, 1.0)
	var x: float = at(RAMPS[0].at + RAMP_LENGTH + JUMP_LENGTH * 0.5).pos.x
	var z := -HALF_Z + going * lerpf(-4.6, 4.6, moved)
	return {"pos": Vector3(x, absf(sin(moved * PI * 5.0)) * 0.9, z), "heading": 0.0 if going < 0.0 else PI}
