## The 8 cars with their drivers, wheels and wind-up keys: their meshes, and where each one is at a scene time.
extends RefCounted

const Track := preload("res://scripts/track.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const HatShapes := preload("res://scripts/hat_shapes.gd")

## The wheel: the tire's corners and half width, the cream hub and how far from the middle it lies, and the bar's
## half height and half length and how far its ends are.
const TIRE_SIDES := 12
const TIRE_HALF_WIDTH := 0.225
const HUB_SIDES := 6
const HUB_RADIUS := 0.25
const HUB_OUT := 0.25
const BAR := Vector2(0.045, 0.4)
const BAR_OUT := 0.27
const BAR_COLOR := Color("#8a8a86")
## What the speed scene's eight drivers wear, in car order. The game's drivers wear their player's look.
const HATS: Array[String] = ["ears", "antenna", "bow", "cap", "tuft", "party", "cap", "bow"]
## Makes the farthest head at least 29 px on an 844x390 phone.
const DRIVER_SCALE := 1.32
## The driver's mesh units: the head's middle over the neck, and the face's measures from that middle.
const HEAD_AT := Vector3(0, 1.25, 0)
const EYE_X := 0.34
const MOUTH_AT := Vector3(0, -0.34, 0.87)
const CHEEK := Color("#f28b8b")
## The skull ball's three radii.
const SKULL := Vector3(1.0, 0.95, 0.95)
## The smile: its half width, its middle under the head's, how far the corners rise, and the beads on each side.
const SMILE_HALF := 0.17
const SMILE_LOW := -0.39
const SMILE_RISE := 0.1
const SMILE_STEPS := 2
const SMILE_BEAD := Vector3(0.065, 0.055, 0.07)
## The bow over one ear: its middle from the head's, its lean down the side of the head, and its size against the bow
## on top. So small, it keeps as far back from the face as the ears do.
const BOW_SIDE_AT := Vector3(1.08, 0.25, 0)
const BOW_SIDE_LEAN_DEG := -50.0
const BOW_SIDE_SIZE := 0.8
## The party hat: a cone of stripes this high and wide at its foot, which is sunk into the top of the head so that no
## gap shows, under a pompom. It stands about one head radius over the head.
const PARTY_HIGH := 1.0
const PARTY_RADIUS := 0.62
const PARTY_SUNK := 0.15
const PARTY_STRIPES := 5
const PARTY_POMPOM := 0.24

var cars: Array[Node3D] = []
var wheels: MultiMeshInstance3D
var keys: MultiMeshInstance3D

var _kit: Kit
var _drivers := Track.drivers()
var _states: Array[Dictionary] = []


func _init(kit: Kit) -> void:
	_kit = kit


func build(parent: Node) -> void:
	var blank: Array[Transform3D] = []
	blank.resize(Track.CARS * 4)
	blank.fill(Transform3D.IDENTITY)
	wheels = _kit.multi(wheel_mesh(), "Wheels", blank, true, parent)
	keys = _kit.multi(key_mesh(), "Keys", blank.slice(0, Track.CARS), true, parent)
	for i in Track.CARS:
		var car := _kit.instance(body_mesh(PlayerColors.of(i)), "Car%d" % i, true, parent)
		var driver := _kit.instance(driver_mesh(PlayerColors.of(i), HATS[i]), "Driver",
			true, car)
		driver.position = CarParts.DRIVER_AT
		cars.append(car)
		_states.append({})


func place(t: float) -> void:
	for i in cars.size():
		_place_car(i, t)


func airborne(car: int) -> bool:
	return _states[car].airborne


## Laps finished plus one, from 1.
func lap(car: int) -> int:
	return maxi(1, floori((_states[car].s - Track.FINISH) / Track.LAP) + 1)


## Car numbers, the leader first.
func places() -> Array[int]:
	var order: Array[int] = []
	for i in cars.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return _states[a].s > _states[b].s)
	return order


func _place_car(i: int, t: float) -> void:
	var state := Track.car(_drivers[i], t)
	_states[i] = state
	var road := Track.at(state.s, state.lateral)
	var basis := Basis.looking_at(road.forward) * Basis(Vector3.RIGHT, state.pitch) * Basis(Vector3.BACK, state.lean)
	var car := cars[i]
	car.transform = Transform3D(basis, road.pos + Vector3.UP * state.height)
	# The driver's face stays toward the viewer whichever way the car drives.
	(car.get_node("Driver") as Node3D).basis = (basis.inverse() * Basis(Vector3.RIGHT, -0.6)).scaled_local(
		Vector3.ONE * DRIVER_SCALE)
	var spin := Basis(Vector3.RIGHT, -fposmod(state.s / CarParts.WHEEL_RADIUS, TAU))
	for w in 4:
		wheels.multimesh.set_instance_transform(i * 4 + w, car.transform * Transform3D(spin, CarParts.WHEEL_AT[w]))
	var wind := Basis(Vector3.BACK, fposmod(t * 4.0 + i, TAU))
	keys.multimesh.set_instance_transform(i, car.transform * Transform3D(wind, Vector3(0, 1.0, 2.25)))


func body_mesh(color: Color) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.block(Vector3.ZERO, Vector2(1.9, 4.0), Vector2(0.35, 1.2), Vector2(0.75, 0.25), color)
	m.block(Vector3(0, 0, -1.15), Vector2(0.5, 1.3), Vector2(1.15, 1.27), Vector2(0.2, 0.05), Kit.WHITE)
	m.block(Vector3(0, 0, 0.35), Vector2(1.5, 1.5), Vector2(1.15, 1.35), Vector2(0.5, 0.1), color.darkened(0.3))
	m.box(Vector3(0, 0.5, -2.0), Vector3(1.4, 0.25, 0.2), Kit.INK)
	for x: float in [-0.55, 0.55]:
		m.ball(Vector3(x, 0.85, -1.97), Vector3(0.22, 0.22, 0.14), Color("#fff6b0"), Vector2i(8, 4))
	return m.mesh(_kit.material)


## Built around the neck, the face toward +Z. The head is big so it reads from across the room.
func driver_mesh(color: Color, hat: String) -> ArrayMesh:
	var m := Models.Mesher.new()
	add_torso(m, color)
	add_skull(m, color)
	for x: float in [-EYE_X, EYE_X]:
		m.ball(HEAD_AT + Vector3(x, 0.08, 0.9), Vector3(0.15, 0.19, 0.09), Kit.INK, Vector2i(8, 4))
		add_cheek(m, x)
	add_smile(m)
	add_hat(m, color, hat)
	return m.mesh(_kit.material)


# The parts of a driver that every pose shares.
static func add_torso(m: Models.Mesher, color: Color) -> void:
	m.cylinder(Vector3(0, 0.3, 0), Vector3(0.62, 0.42, 0.6), color.darkened(0.15))


static func add_skull(m: Models.Mesher, color: Color) -> void:
	m.ball(HEAD_AT, SKULL, color.lightened(0.45), Vector2i(14, 9))


## A small smile of beads along the skull, the corners up: a flat oval seen from above looks sad.
static func add_smile(m: Models.Mesher) -> void:
	for step in range(-SMILE_STEPS, SMILE_STEPS + 1):
		var along := float(step) / SMILE_STEPS
		var x := along * SMILE_HALF
		var y := SMILE_LOW + along * along * SMILE_RISE
		var z := SKULL.z * sqrt(1.0 - pow(x / SKULL.x, 2.0) - pow(y / SKULL.y, 2.0))
		m.ball(HEAD_AT + Vector3(x, y, z), SMILE_BEAD, Kit.INK, Vector2i(6, 3))


## The cheek under the eye that is `eye_x` from the middle.
static func add_cheek(m: Models.Mesher, eye_x: float) -> void:
	m.ball(HEAD_AT + Vector3(eye_x * 1.7, -0.2, 0.77), Vector3(0.14, 0.09, 0.08), CHEEK, Vector2i(6, 3))


static func add_hat(m: Models.Mesher, color: Color, hat: String) -> void:
	_hat(m, HEAD_AT, color.darkened(0.2), hat)


static func _hat(m: Models.Mesher, head: Vector3, deep: Color, hat: String) -> void:
	var top := head + Vector3(0, 0.95, 0)
	match hat:
		"ears":
			for x: float in [-0.65, 0.65]:
				m.ball(top + Vector3(x, -0.1, 0), Vector3(0.34, 0.45, 0.2), deep, Vector2i(8, 5))
		"antenna":
			m.cylinder(top + Vector3(0, 0.3, 0), Vector3(0.07, 0.07, 0.6), Kit.INK, 6)
			m.ball(top + Vector3(0, 0.68, 0), Vector3.ONE * 0.22, Kit.WHITE, Vector2i(8, 5))
		"bow":
			HatShapes.bow(m, top + Vector3(0, 0.12, 0), deep, Basis.IDENTITY, 1.0)
		CarParts.BOW_SIDE:
			HatShapes.bow(m, head + BOW_SIDE_AT, deep, Basis(Vector3.BACK, deg_to_rad(BOW_SIDE_LEAN_DEG)),
				BOW_SIDE_SIZE)
		"cap", CarParts.CAP_SIDE:
			# The peak: forward over the eyes, or turned toward one side.
			HatShapes.cap(m, head, deep, hat == CarParts.CAP_SIDE)
		"tuft":
			HatShapes.tuft(m, top)
		"party":
			_party_hat(m, top, deep)


## A pointed hat in stripes with a pompom. Seen from above, the stripes are rings round the pompom.
static func _party_hat(m: Models.Mesher, top: Vector3, deep: Color) -> void:
	var foot := top + Vector3(0, -PARTY_SUNK, 0)
	var step := PARTY_HIGH / PARTY_STRIPES
	for i in PARTY_STRIPES:
		var low := PARTY_RADIUS * (1.0 - float(i) / PARTY_STRIPES)
		var high := PARTY_RADIUS * (1.0 - float(i + 1) / PARTY_STRIPES)
		# Deep at the foot, against the pale skin, and at the point, under the white pompom.
		m.cylinder(foot + Vector3(0, step * (i + 0.5), 0), Vector3(low, high, step),
			deep if i % 2 == 0 else Kit.WHITE, 12)
	m.ball(foot + Vector3(0, PARTY_HIGH, 0), Vector3.ONE * PARTY_POMPOM, Kit.WHITE, Vector2i(8, 5))


## Few triangles, as a race holds up to 18 wheels: a round tire, and on each face a cream hub and a bar that shows it
## turn. The hub has no side of its own, and the bar only the two ends that stand out of the tire.
func wheel_mesh() -> ArrayMesh:
	var m := Models.Mesher.new()
	var tire := _ring(CarParts.WHEEL_RADIUS, TIRE_SIDES)
	var hub := _ring(HUB_RADIUS, HUB_SIDES)
	var wide := Vector3(TIRE_HALF_WIDTH, 0, 0)
	# The tread is shaded round.
	for i in TIRE_SIDES:
		var a := tire[i]
		var b := tire[(i + 1) % TIRE_SIDES]
		m.tri([a - wide, b - wide, b + wide], Kit.INK, [a.normalized(), b.normalized(), b.normalized()])
		m.tri([a - wide, b + wide, a + wide], Kit.INK, [a.normalized(), b.normalized(), a.normalized()])
	for face: float in [-1.0, 1.0]:
		var out := Vector3(face, 0, 0)
		_disc(m, tire, out * TIRE_HALF_WIDTH, Kit.INK, out)
		_disc(m, hub, out * HUB_OUT, Kit.CREAM, out)
		var end := out * BAR_OUT
		var high := Vector3(0, BAR.x, 0)
		var long := Vector3(0, 0, BAR.y)
		m.quad([end - high - long, end + high - long, end + high + long, end - high + long], BAR_COLOR, out)
	return m.mesh(_kit.material)


# The corners of a round face across the axle (X), one of them straight down.
static func _ring(radius: float, sides: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in sides:
		out.append(Vector3(0, cos(TAU * i / sides), sin(TAU * i / sides)) * radius)
	return out


# A flat round face, cut into a fan from its first corner.
static func _disc(m: Models.Mesher, ring: PackedVector3Array, at: Vector3, color: Color, out: Vector3) -> void:
	for i in range(1, ring.size() - 1):
		m.flat(at + ring[0], at + ring[i], at + ring[i + 1], color, out)


## The wind-up key at the back of a car; it turns around its stem.
func key_mesh() -> ArrayMesh:
	var m := Models.Mesher.new()
	var metal := Color("#c9ced6")
	m.cylinder(Vector3.ZERO, Vector3(0.11, 0.11, 0.6), metal, 6, Basis(Vector3.RIGHT, PI / 2.0))
	for x: float in [-0.35, 0.35]:
		m.ball(Vector3(x, 0, 0.35), Vector3(0.34, 0.26, 0.09), metal, Vector2i(8, 4))
	return m.mesh(_kit.material)
