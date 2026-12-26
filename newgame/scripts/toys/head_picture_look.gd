## Which animal, face and hat a flat head shows. A name that is not in its list becomes the list's plain one, so a look
## from a newer or broken message still paints.
extends RefCounted

const ANIMALS: Array[String] = ["bear", "cat", "bunny", "dog", "frog", "elephant", "lion", "dino"]
const FACES: Array[String] = ["smile", "wink", "tongue", "teeth", "googly", "star", "cool", "angel"]
const HATS: Array[String] = ["none", "antenna", "bow", "cap", "tuft", "party"]

var animal: String
var face: String
var hat: String


func _init(look_animal := "bear", look_face := "smile", look_hat := "none") -> void:
	animal = look_animal if ANIMALS.has(look_animal) else "bear"
	face = look_face if FACES.has(look_face) else "smile"
	hat = look_hat if HATS.has(look_hat) else "none"
