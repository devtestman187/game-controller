## A mesh that a store drops is freed: nothing else that remembers something about a mesh may hold it. And what a toy
## keeps of its look is its own.
extends "res://tests/case.gd"

const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Crown := preload("res://scripts/town/town_crown.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const Heads := preload("res://scripts/toys/heads.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const WorkerToy := preload("res://scripts/shape/worker_toy.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")


func _outlined() -> WeakRef:
	var meshes := DriverMesh.new(Kit.new(), [CarLook.of("a", PlayerLook.new(0))] as Array[CarLook])
	Poses.keep(meshes, "a")
	var out: WeakRef = weakref(meshes.mesh_of("a", 0, 0))
	return out


func test_outlines_do_not_hold_a_dropped_driver() -> void:
	DriverMesh.forget()
	var mesh := _outlined()
	check(mesh.get_ref() != null, "kept while the store has it")
	DriverMesh.forget()
	check(mesh.get_ref() == null, "freed with the store's entry")


func _crowned() -> WeakRef:
	var maker := Toy.new(Kit.new())
	var toy := maker.make(PlayerLook.new(0), false, false, true)
	Crown.put_on(toy, maker.material()).visible = true
	var out: WeakRef = weakref((toy.get_node("Body") as MeshInstance3D).mesh)
	toy.free()
	return out


func test_a_crown_does_not_hold_a_dropped_toy() -> void:
	Toy._built.clear()
	var mesh := _crowned()
	check(mesh.get_ref() != null, "kept while the store has it")
	Toy._built.clear()
	check(mesh.get_ref() == null, "freed with the store's entry")


## toy_meshes.gd files a halo by animal and hat alone: its place is the hat's height, which no color changes.
func test_a_hat_is_as_high_in_every_color() -> void:
	for animal: String in PlayerLook.ANIMALS:
		for hat: String in CarParts.PICKABLE_HATS:
			var head := Heads.of(animal)
			var want := HeadMesh.hat_top(head, PlayerColors.of(0), hat)
			for color in range(1, 8):
				# The height is kept from the color before; forgotten, it is worked out in this one.
				HeadMesh._tops.clear()
				eq(HeadMesh.hat_top(head, PlayerColors.of(color), hat), want, "%s %s %d" % [animal, hat, color])


func test_a_worker_toy_keeps_its_own_copy_of_its_look() -> void:
	var toy := WorkerToy.new()
	var look := PlayerLook.new(0)
	toy.configure(look)
	var want := toy.ring_color()
	look.color = 1
	eq(toy.ring_color(), want, "the toy's color after the caller's look changed")
	toy.free()
