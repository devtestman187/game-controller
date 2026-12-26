## Every driver mesh of a race, one per car and pose, all built at once so that a change of pose only swaps the mesh.
## A driver is the player's animal with their hat and face; plain has no arms, the others have arms with white hands
## and the face of the moment. In a mesh's units the head is a ball of radius 1, the face looks toward +Z and +X is
## the driver's left.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const Moment := preload("res://scripts/shape/worker_faces.gd")
const Heads := preload("res://scripts/toys/heads.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Pen := preload("res://scripts/toys/face_pen.gd")
const Angel := preload("res://scripts/toys/angel.gd")

## Where the arms start: inside the torso, the driver's right one mirrored.
const SHOULDER := Vector3(0.5, 0.45, 0.0)
const HAND_RADIUS := 0.42
## An arm thins a little from the shoulder to the hand.
const ARM_RADII := Vector2(0.24, 0.21)
## Darker than the torso, so that an arm stands out against its own car.
const ARM_SHADE := 0.3
## Where the hands are, the driver's right one first. Turn is written for a bend to the right: both hands on a wheel
## that is turned, the inner one low.
const TURN_HANDS: Array[Vector3] = [Vector3(-1.35, 0.35, 0.75), Vector3(1.25, 1.45, 0.75)]
## Thrown forward, to hold on.
const BUMP_HANDS: Array[Vector3] = [Vector3(-0.85, 0.7, 1.55), Vector3(0.85, 0.7, 1.55)]
## Flung out, not level with each other.
const BUMPED_HANDS: Array[Vector3] = [Vector3(-1.85, 1.3, 0.0), Vector3(1.75, 0.35, 0.0)]
## Well clear of the head and the hats, as the approved sketch has them: from above the arms show.
const GAIN_HANDS: Array[Vector3] = [Vector3(-1.65, 2.0, 0.1), Vector3(1.65, 2.0, 0.1)]
## The left one goes on up and out past the hat: from above it reads as one raised arm.
const WIN_HANDS: Array[Vector3] = [Vector3(-1.65, 2.0, 0.1), Vector3(1.8, 2.65, 0.1)]
## How far the head looks into a bend, about its own upright middle: it keeps its place.
const TURN_YAW_DEG := 30.0
## A turn to the left has its own slot after the kinds, of which TURN stands for the right one.
const LEFT_SLOT := DriverState.Kind.WIN + 1
## Corners round the skull and its rings.
const SKULL_DETAIL := Vector2i(14, 9)
## How much higher than on Shape Race's toy the angel's wings sit, in head radii: clear of the car's cabin.
const WING_LIFT := 0.45

## The meshes of one car: one a slot.
const SLOTS := LEFT_SLOT + 1

## Every mesh built so far, by color set, look and slot: a later race takes them as they are.
static var _built: Dictionary[String, ArrayMesh] = {}
## Each look's head with its hat and halo round the origin, and each animal's wings in their place on the driver.
static var _heads: Dictionary[String, Inked] = {}
static var _wings: Dictionary[float, Inked] = {}

var _material: Material
var _meshes: Dictionary[String, Array] = {}


func _init(kit: Kit, looks: Array[CarLook]) -> void:
	_material = kit.material
	for look in looks:
		var slots: Array[ArrayMesh] = []
		for slot in SLOTS:
			slots.append(mesh_in(look, slot))
		_meshes[look.id] = slots


## Drops the kept meshes, so that a test sees what gets built from then on.
static func forget() -> void:
	_built.clear()
	_heads.clear()
	_wings.clear()


static func kept() -> int:
	return _built.size()


## The mesh of this look in one of the SLOTS, built the first time; it wears this kit's one material.
func mesh_in(look: CarLook, slot: int) -> ArrayMesh:
	var key := "%s %s %d" % [look.paint_key(), look.hat, slot]
	if not _built.has(key):
		_built[key] = _build(look, slot)
	var out := _built[key]
	out.surface_set_material(0, _material)
	return out


## The mesh of car `id` in `pose`. `side` is race_driver_state.gd's and counts for a turn only; a turn that leans to
## neither side is plain.
func mesh_of(id: String, pose: DriverState.Kind, side: int) -> ArrayMesh:
	var slot: int = pose
	if pose == DriverState.Kind.TURN and side <= 0:
		slot = LEFT_SLOT if side < 0 else DriverState.Kind.PLAIN
	return _meshes[id][slot]


## This look's head and wings, built ahead of its slots, which then only put them together.
static func keep_head(look: CarLook) -> void:
	_head(look)
	if Faces.known(look.face) == "angel":
		_wings_of(look)


func _build(look: CarLook, slot: int) -> ArrayMesh:
	# A turn is written for a bend to the right; the left one is its mirror.
	var side := -1 if slot == LEFT_SLOT else 1
	var pose := DriverState.Kind.TURN if slot == LEFT_SLOT else slot as DriverState.Kind
	var color := look.ink()
	var m := Inked.new()
	SpeedCars.add_torso(m, color)
	if pose != DriverState.Kind.PLAIN:
		for hand in _hands(pose):
			_add_arm(m, color, hand * Vector3(side, 1, 1))
	if Faces.known(look.face) == "angel":
		m.take(_wings_of(look))
	var from := m.corners()
	m.take(_head(look))
	var pen := Pen.new(Heads.of(look.animal))
	Faces.draw(pen, look.face, _face_of(pose))
	m.take(pen)
	# The driver's right is -X, which a turn about +Y by a negative angle brings the face to.
	var yaw := deg_to_rad(-TURN_YAW_DEG * side) if pose == DriverState.Kind.TURN else 0.0
	m.move(from, Transform3D(Basis(Vector3.UP, yaw), SpeedCars.HEAD_AT))
	return m.mesh(_material)


static func _head(look: CarLook) -> Inked:
	var key := "%s %s" % [look.paint_key(), look.hat]
	if not _heads.has(key):
		var head := Heads.of(look.animal)
		var color := look.ink()
		var m := Inked.new()
		m.ball(Vector3.ZERO, SpeedCars.SKULL, color.lightened(HeadMesh.PALER), SKULL_DETAIL)
		HeadMesh.add(m, head, color)
		HeadMesh.add_hat(m, head, color, look.hat)
		if Faces.known(look.face) == "angel":
			Angel.halo(m, head.halo_high, HeadMesh.hat_top(head, color, look.hat))
		# No ink line, as nothing else on the track has one; it would double the triangles of eight heads.
		HeadMesh.add_details(m, head, color)
		_heads[key] = m
	return _heads[key]


# The toy's wings, taken from its body's units to the driver's.
static func _wings_of(look: CarLook) -> Inked:
	var back := Heads.of(look.animal).wings_back_driving
	if not _wings.has(back):
		var m := Inked.new()
		Angel.wings(m, back)
		var size := 1.0 / Meshes.HEAD_R
		var at := SpeedCars.HEAD_AT + Vector3(0, WING_LIFT - Meshes.HEAD_HIGH * size, 0)
		m.move(0, Transform3D(Basis.from_scale(Vector3.ONE * size), at))
		_wings[back] = m
	return _wings[back]


# What the face does in a pose: cheering for a gain or a win, effort to hold on, surprise when bumped.
static func _face_of(pose: DriverState.Kind) -> int:
	match pose:
		DriverState.Kind.GAIN, DriverState.Kind.WIN:
			return Moment.Face.DELIGHTED
		DriverState.Kind.BUMP:
			return Moment.Face.STRAINING
		DriverState.Kind.BUMPED:
			return Moment.Face.OOPS
		_:
			return Moment.Face.CALM


static func _hands(pose: DriverState.Kind) -> Array[Vector3]:
	match pose:
		DriverState.Kind.TURN:
			return TURN_HANDS
		DriverState.Kind.BUMP:
			return BUMP_HANDS
		DriverState.Kind.BUMPED:
			return BUMPED_HANDS
		DriverState.Kind.GAIN:
			return GAIN_HANDS
		_:
			return WIN_HANDS


static func _add_arm(m: Models.Mesher, color: Color, to: Vector3) -> void:
	var from := SHOULDER * Vector3(signf(to.x), 1, 1)
	var way := to - from
	m.cylinder(from + way * 0.5, Vector3(ARM_RADII.x, ARM_RADII.y, way.length()), color.darkened(ARM_SHADE), 8,
		Basis(Quaternion(Vector3.UP, way.normalized())))
	m.ball(to, Vector3.ONE * HAND_RADIUS, Kit.WHITE, Vector2i(10, 6))
