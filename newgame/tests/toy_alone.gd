## A head's parts, its hat and a face's mouth, each alone as a mesh to measure; the game only builds them into wholes.
extends RefCounted

const Head := preload("res://scripts/toys/head.gd")
const Heads := preload("res://scripts/toys/heads.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Pen := preload("res://scripts/toys/face_pen.gd")
const Shapes := preload("res://scripts/toys/face_shapes.gd")
const Today := preload("res://scripts/shape/worker_faces.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")


## The head's parts as they are drawn, outline and all, without the skull and the hat.
static func parts(head: Head, color: Color) -> ArrayMesh:
	var m := Inked.new()
	HeadMesh.add(m, head, color)
	m.outline(HeadMesh.EDGE)
	HeadMesh.add_details(m, head, color)
	return m.mesh(Meshes.material())


## The hat without its outline; empty for no hat.
static func hat(head: Head, color: Color, hat_name: String) -> ArrayMesh:
	var m := Inked.new()
	HeadMesh.add_hat(m, head, color, hat_name)
	return m.mesh(Meshes.material()) if m.corners() > 0 else ArrayMesh.new()


## A picked face's mouth.
static func mouth(animal: String, face_name: String) -> ArrayMesh:
	var pen := Pen.new(Heads.of(animal))
	Shapes.mouth(pen, Faces.known(face_name))
	return pen.mesh(Today.material())


## The mouth of a face of the moment.
static func moment_mouth(animal: String, face: int) -> ArrayMesh:
	var pen := Pen.new(Heads.of(animal))
	Today.mouth(pen, face)
	return pen.mesh(Today.material())
