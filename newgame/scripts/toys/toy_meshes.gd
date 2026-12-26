## The body of an animal toy of Shape Race: torso, head and hat in one mesh, standing as worker_meshes' body does,
## so that the toy stays 4 draws. It is built from pieces, each a step of its own; every piece and mesh is made once
## and kept.
extends RefCounted

const PlayerLook := preload("res://scripts/player_look.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const Heads := preload("res://scripts/toys/heads.gd")
const Head := preload("res://scripts/toys/head.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Angel := preload("res://scripts/toys/angel.gd")
const Step := preload("res://scripts/town/town_step.gd")

static var _built: Dictionary[String, ArrayMesh] = {}
static var _pieces: Dictionary[String, Inked] = {}
static var _corners := 0


static func forget() -> void:
	_built.clear()
	_pieces.clear()
	_corners = 0


## The corners of all the pieces built so far.
static func corners_built() -> int:
	return _corners


## A body's building in small steps, each of which can be called on its own, in any order, and again.
static func steps(look: PlayerLook, animal: String, face_name: String, away: bool) -> Array[Step]:
	var head := Heads.of(animal)
	var angel := Faces.known(face_name) == "angel"
	var out: Array[Step] = [Step.new("toy torso", _torso.bind(look)), Step.new("toy head", _parts.bind(look, head)),
		Step.new("toy hat", _hat.bind(look, head))]
	if angel:
		out.append(Step.new("toy halo", _halo.bind(look, head)))
		out.append(Step.new("toy wings", _wings.bind(head)))
	out.append(Step.new("toy body", body.bind(look, animal, face_name, away)))
	return out


static func body(look: PlayerLook, animal: String, face_name: String, away: bool) -> ArrayMesh:
	var head := Heads.of(animal)
	var angel := Faces.known(face_name) == "angel"
	var key := "%s %s %s %s %s" % [head.animal, look.paint_key(), look.hat, angel, away]
	if not _built.has(key):
		var m := Inked.new()
		m.take(_torso(look))
		m.take(_parts(look, head))
		m.take(_hat(look, head))
		if angel:
			m.take(_halo(look, head))
			m.take(_wings(head))
		if away:
			m.gray()
		_built[key] = m.mesh(Meshes.material())
	return _built[key]


static func _keep(key: String, piece: Inked) -> Inked:
	_pieces[key] = piece
	_corners += piece.corners()
	return piece


## The torso and the skull.
static func _torso(look: PlayerLook) -> Inked:
	var key := "torso " + look.paint_key()
	if _pieces.has(key):
		return _pieces[key]
	var color := look.ink()
	var m := Inked.new()
	m.ball(Meshes.TORSO_AT, Meshes.TORSO, color, Meshes.TORSO_DETAIL)
	var from := m.corners()
	m.ball(Vector3.ZERO, SpeedCars.SKULL, color.lightened(HeadMesh.PALER), Meshes.SKULL_DETAIL)
	m.move(from, Meshes.head_place())
	m.outline(Meshes.EDGE)
	return _keep(key, m)


## The head's parts with their ink, and what lies on them without.
static func _parts(look: PlayerLook, head: Head) -> Inked:
	var key := "parts %s %s" % [head.animal, look.paint_key()]
	if _pieces.has(key):
		return _pieces[key]
	var color := look.ink()
	var m := Inked.new()
	HeadMesh.add(m, head, color)
	m.move(0, Meshes.head_place())
	m.outline(Meshes.EDGE)
	var from := m.corners()
	HeadMesh.add_details(m, head, color)
	m.move(from, Meshes.head_place())
	return _keep(key, m)


static func _hat(look: PlayerLook, head: Head) -> Inked:
	var key := "hat %s %s %s" % [head.animal, look.paint_key(), look.hat]
	if _pieces.has(key):
		return _pieces[key]
	var m := Inked.new()
	HeadMesh.add_hat(m, head, look.ink(), look.hat)
	m.move(0, Meshes.head_place())
	m.outline(Meshes.EDGE)
	return _keep(key, m)


static func _halo(look: PlayerLook, head: Head) -> Inked:
	var key := "halo %s %s" % [head.animal, look.hat]
	if _pieces.has(key):
		return _pieces[key]
	var m := Inked.new()
	Angel.halo(m, head.halo_high, HeadMesh.hat_top(head, look.ink(), look.hat))
	m.move(0, Meshes.head_place())
	m.outline(Meshes.EDGE)
	return _keep(key, m)


static func _wings(head: Head) -> Inked:
	var key := "wings %.1f" % head.wings_back
	if _pieces.has(key):
		return _pieces[key]
	var m := Inked.new()
	Angel.wings(m, head.wings_back)
	m.outline(Meshes.EDGE)
	return _keep(key, m)
