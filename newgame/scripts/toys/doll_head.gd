## A toy's head as Rally's drivers and the town's toys wear it, in units of a head of radius 1 round its middle: the
## skull, the animal's parts, the hat, the angel's halo, and the face of the moment on them; and the angel's wings for a
## body under such a head. No ink line: nothing on the track or in the town has one, and it would double the triangles.
extends RefCounted

const PlayerLook := preload("res://scripts/player_look.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const Heads := preload("res://scripts/toys/heads.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Pen := preload("res://scripts/toys/face_pen.gd")
const Angel := preload("res://scripts/toys/angel.gd")
const Moment := preload("res://scripts/shape/worker_faces.gd")
const KeptFew := preload("res://scripts/kept_few.gd")

## Corners round the skull and its rings.
const SKULL_DETAIL := Vector2i(14, 9)
## How much higher than on Shape Race's toy the angel's wings sit in a car, in head radii: clear of the cabin.
const CAR_WING_LIFT := 0.45
## No bounds on the halo's height.
const ANY_HIGH := Vector2(0, INF)
## The wings come this much closer than behind Shape Race's mane (worker_toy.gd's body units), for the thinner body of
## the town's toy.
const WINGS_NEARER := 0.4

## Each look's head without its face: taken into a body at once, so there is room for a few looks, 0.5 MB each. And the
## wings by their place.
static var _heads := KeptFew.new(1600000)
static var _wings: Dictionary[Vector3, Inked] = {}


static func forget() -> void:
	_heads.clear()
	_wings.clear()


## Adds the head with this moment's face (worker_faces.gd's Face) at `at`. `halo` is as in head().
static func add(m: Inked, look: PlayerLook, face: int, at: Transform3D, halo := ANY_HIGH) -> void:
	var from := m.corners()
	m.take(head(look, halo))
	var pen := Pen.new(Heads.of(look.animal))
	Faces.draw(pen, look.face, face)
	m.take(pen)
	m.move(from, at)


## What the town's toy (town_toy.gd) wears on its neck at `at`: the head with its calm or, for a winner, delighted
## face, and before it an angel's wings. `halo` is as in head().
static func add_to_toy(m: Inked, look: PlayerLook, wins: bool, at: Transform3D, halo: Vector2) -> void:
	if look.face == "angel":
		var animal := Heads.of(look.animal)
		m.take(wings(maxf(0.0, animal.wings_back - WINGS_NEARER), animal.wings_drop, 0.0))
	add(m, look, Moment.Face.DELIGHTED if wins else Moment.Face.CALM, at, halo)


## Where this animal's head wants the crown, against the usual place.
static func crown_place(animal: String) -> Transform3D:
	return Heads.of(animal).crown_place


## The head without a face: what takes long, so that a loading step can make it ahead. An angel's halo is kept
## between `halo`'s two heights: what stands over the head below it, the room above it. Read it, never write into it.
static func head(look: PlayerLook, halo := ANY_HIGH) -> Inked:
	for piece in head_pieces(look, halo):
		piece.call()
	return _heads.take(_key(look, halo))


## head() in pieces, to be called in turn: the last one keeps the head. None when it is kept already.
static func head_pieces(look: PlayerLook, halo := ANY_HIGH) -> Array[Callable]:
	var key := _key(look, halo)
	var out: Array[Callable] = []
	if _heads.has(key):
		return out
	var animal := Heads.of(look.animal)
	var color := look.ink()
	var hat := look.hat
	var angel := Faces.known(look.face) == "angel"
	var m := Inked.new()
	out.append(func() -> void:
		m.ball(Vector3.ZERO, SpeedCars.SKULL, color.lightened(HeadMesh.PALER), SKULL_DETAIL))
	out.append(func() -> void: HeadMesh.add(m, animal, color))
	out.append(func() -> void:
		HeadMesh.add_hat(m, animal, color, hat)
		if angel:
			var over := maxf(maxf(animal.halo_high, halo.x), HeadMesh.hat_top(animal, color, hat) + Angel.HALO_GAP)
			Angel.halo(m, minf(over, halo.y), -Angel.HALO_GAP))
	out.append(func() -> void:
		HeadMesh.add_details(m, animal, color)
		_heads.put(key, m, m.corners() * 40))
	return out


static func _key(look: PlayerLook, halo: Vector2) -> String:
	return "%s %s %s" % [look.paint_key(), look.hat, halo]


## Shape Race's wings, taken from its body's units to a body whose head is SpeedCars'; `back` further behind and
## `drop` lower than usual on Shape Race's toy, then `lift` head radii up.
static func wings(back: float, drop: float, lift: float) -> Inked:
	var key := Vector3(back, drop, lift)
	if not _wings.has(key):
		var m := Inked.new()
		Angel.wings(m, back, drop)
		var size := 1.0 / Meshes.HEAD_R
		var at := SpeedCars.HEAD_AT + Vector3(0, lift - Meshes.HEAD_HIGH * size, 0)
		m.move(0, Transform3D(Basis.from_scale(Vector3.ONE * size), at))
		_wings[key] = m
	return _wings[key]
