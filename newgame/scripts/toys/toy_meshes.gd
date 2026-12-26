## The body of an animal toy of Shape Race: torso, head and hat in one mesh, standing as worker_meshes' body does,
## so that the toy stays 4 draws. Every mesh is made once and kept.
extends RefCounted

const PlayerLook := preload("res://scripts/player_look.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const Heads := preload("res://scripts/toys/heads.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Angel := preload("res://scripts/toys/angel.gd")

static var _built: Dictionary[String, ArrayMesh] = {}


static func forget() -> void:
	_built.clear()


static func body(look: PlayerLook, animal: String, face_name: String, away: bool) -> ArrayMesh:
	var head := Heads.of(animal)
	var angel := Faces.known(face_name) == "angel"
	var key := "%s %s %s %s %s" % [head.animal, look.paint_key(), look.hat, angel, away]
	if not _built.has(key):
		var color := look.ink()
		var m := Inked.new()
		m.ball(Meshes.TORSO_AT, Meshes.TORSO, color, Meshes.TORSO_DETAIL)
		var from := m.corners()
		m.ball(Vector3.ZERO, SpeedCars.SKULL, color.lightened(HeadMesh.PALER), Meshes.SKULL_DETAIL)
		HeadMesh.add(m, head, color)
		HeadMesh.add_hat(m, head, color, look.hat)
		if angel:
			Angel.halo(m, head.halo_high, HeadMesh.hat_top(head, color, look.hat))
		m.move(from, Meshes.head_place())
		if angel:
			Angel.wings(m)
		m.outline(Meshes.EDGE)
		from = m.corners()
		HeadMesh.add_details(m, head, color)
		m.move(from, Meshes.head_place())
		if away:
			m.gray()
		_built[key] = m.mesh(Meshes.material())
	return _built[key]
