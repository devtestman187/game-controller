## The faces a player can pick, and today's faces of a moment, each on an animal's head. A face is one mesh, made
## once and kept. The angel's halo and wings are part of the body (angel.gd), so a moment keeps them.
extends RefCounted

const Heads := preload("res://scripts/toys/heads.gd")
const Head := preload("res://scripts/toys/head.gd")
const Pen := preload("res://scripts/toys/face_pen.gd")
const Shapes := preload("res://scripts/toys/face_shapes.gd")
const Today := preload("res://scripts/shape/worker_faces.gd")
const Step := preload("res://scripts/town/town_step.gd")

const NAMES: Array[String] = ["smile", "wink", "tongue", "teeth", "googly", "star", "cool", "angel"]
## The picked faces whose eyes stay through a moment: they are worn, like a thing.
const KEPT_EYES: Array[String] = ["cool", "star"]

static var _built: Dictionary[String, ArrayMesh] = {}


static func forget() -> void:
	_built.clear()


## How many faces have been built.
static func kept() -> int:
	return _built.size()


## The face's name; the smile for one that is not known.
static func known(face_name: String) -> String:
	return face_name if NAMES.has(face_name) else NAMES[0]


## The picked face as it is at rest.
static func mesh(animal: String, face_name: String) -> ArrayMesh:
	var head := Heads.of(animal)
	var face := known(face_name)
	var key := "%s %s" % [head.animal, face]
	if not _built.has(key):
		var pen := Pen.new(head)
		draw(pen, face, Today.Face.CALM)
		_built[key] = pen.mesh(Today.material())
	return _built[key]


## What shows while playing: today's face for effort, surprise and cheering, and the picked one at rest.
static func moment(animal: String, face_name: String, face: int) -> ArrayMesh:
	var picked := known(face_name)
	if _rests(picked, face):
		return mesh(animal, picked)
	var head := Heads.of(animal)
	var key := "%s moment %d %s" % [head.animal, face, picked if KEPT_EYES.has(picked) else ""]
	if not _built.has(key):
		var pen := Pen.new(head)
		draw(pen, picked, face)
		_built[key] = pen.mesh(Today.material())
	return _built[key]


## Draws on the pen what moment() shows, on the pen's own head.
static func draw(pen: Pen, face_name: String, face: int) -> void:
	var picked := known(face_name)
	if _rests(picked, face):
		Shapes.eyes(pen, picked)
		Shapes.mouth(pen, picked)
		Shapes.cheeks(pen, picked)
		return
	if KEPT_EYES.has(picked):
		Shapes.eyes(pen, picked)
	else:
		Today.eyes(pen, face)
	Today.mouth(pen, face)
	Today.cheeks(pen, face)


## The calm face of a toy whose player is away: no pink.
static func away(animal: String) -> ArrayMesh:
	var head := Heads.of(animal)
	var key := head.animal + " away"
	if not _built.has(key):
		var pen := Pen.new(head)
		Today.eyes(pen, Today.Face.CALM)
		Today.mouth(pen, Today.Face.CALM)
		_built[key] = pen.mesh(Today.material())
	return _built[key]


## The faces of a toy that are still to be built, one a step.
static func steps(animal: String, face_name: String) -> Array[Step]:
	var head := Heads.of(animal).animal
	var picked := known(face_name)
	var kept_eyes := picked if KEPT_EYES.has(picked) else ""
	var out: Array[Step] = []
	if not _built.has("%s %s" % [head, picked]):
		out.append(Step.new("toy face", mesh.bind(head, picked)))
	for face in Today.Face.size():
		if not _rests(picked, face) and not _built.has("%s moment %d %s" % [head, face, kept_eyes]):
			out.append(Step.new("toy face", moment.bind(head, picked, face)))
	if not _built.has(head + " away"):
		out.append(Step.new("toy face", away.bind(head)))
	return out


## A picked face's mouth alone, for measuring.
static func mouth(animal: String, face_name: String) -> ArrayMesh:
	var pen := Pen.new(Heads.of(animal))
	Shapes.mouth(pen, known(face_name))
	return pen.mesh(Today.material())


static func moment_mouth(animal: String, face: int) -> ArrayMesh:
	var pen := Pen.new(Heads.of(animal))
	Today.mouth(pen, face)
	return pen.mesh(Today.material())


# Walking is neither effort nor cheering; only the smile blinks.
static func _rests(picked: String, face: int) -> bool:
	return face == Today.Face.CALM or face == Today.Face.CURIOUS or (face == Today.Face.BLINK and picked != NAMES[0])
