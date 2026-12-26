## Shape Race's toy with an animal's head and a picked face, still 4 draws: it moves, strains and cheers as
## worker_toy does, only its body and face are others. Set animal and face_name before configure().
extends "res://scripts/shape/worker_toy.gd"

const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const AnimalFaces := preload("res://scripts/toys/faces.gd")

var animal := "bear"
var face_name := "smile"


func _dress(away: bool) -> void:
	super(away)
	body.mesh = ToyMeshes.body(_look, animal, face_name, away)
	face.mesh = AnimalFaces.away(animal) if away else AnimalFaces.moment(animal, face_name, moments.face)


func _draw() -> void:
	super()
	if not _away:
		face.mesh = AnimalFaces.moment(animal, face_name, moments.face)
