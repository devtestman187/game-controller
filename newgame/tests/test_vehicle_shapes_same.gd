## Every vehicle's full and light body has the corners, normals and colors it had at 982642eb4, before the two share
## their helpers: the MD5 of their bytes, as the engine holds them. It goes with the next change to a body that is meant
## to be seen.
extends "res://tests/case.gd"

const Meshes := preload("res://scripts/vehicles/vehicle_meshes.gd")
const Light := preload("res://scripts/vehicles/light_bodies.gd")
const Pen := preload("res://scripts/vehicles/vehicle_pen.gd")
const Models := preload("res://scripts/models.gd")

const INK := Color("#3494f3")
const FULL: Dictionary[String, String] = {
	"bear": "c04e963ef872cbe569685d69daaa4c20",
	"cat": "0532adf39b63edcbacfcb5449c534c62",
	"bunny": "1323ac03583f595eb10aa4802e4267e5",
	"dog": "d827a2f9b3623c3338c717bf35bb9ad7",
	"frog": "8227c4b821c31294943a9053bc299105",
	"elephant": "0c9bb08a008c67303e1f9409b7fed5c1",
	"lion": "f436cdb2e2b4c5ae1c435ecbe3258f11",
	"dino": "016d62af9c0b7073688fde71410746b6",
}
const LIGHT: Dictionary[String, String] = {
	"bear": "99346b59c403743e23e6a30f9ebaefa1",
	"cat": "26504fad5e98e4811844a85458d32d7a",
	"bunny": "e208933cd2c62d2b95395889bd597bcd",
	"dog": "9c9969efc1f8fd608fcdf1c0d1600c18",
	"frog": "fddd8e95763edbdfae0b4f7d0a3f54df",
	"elephant": "a387cc107a1150794ba8d4be0f73fc4f",
	"lion": "24e14f6cca417e15a9ff761f0737b2a8",
	"dino": "00bf37e8233e813c34abb099b1dcbf9c",
}


func _md5(mesh: ArrayMesh) -> String:
	var arrays := mesh.surface_get_arrays(0)
	var hasher := HashingContext.new()
	hasher.start(HashingContext.HASH_MD5)
	for what: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
		hasher.update(var_to_bytes(arrays[what]))
	return hasher.finish().hex_encode()


func test_every_full_body_is_as_it_was() -> void:
	for animal: String in ["bear", "cat", "bunny", "dog", "frog", "elephant", "lion", "dino"]:
		var m := Pen.new()
		Meshes.draw(m, animal, INK)
		eq(_md5(m.mesh(StandardMaterial3D.new())), FULL.get(animal, ""), animal)


func test_every_light_body_is_as_it_was() -> void:
	for animal: String in ["bear", "cat", "bunny", "dog", "frog", "elephant", "lion", "dino"]:
		var m := Models.Mesher.new()
		Light.body(m, animal, INK)
		eq(_md5(m.mesh(StandardMaterial3D.new())), LIGHT.get(animal, ""), animal)
