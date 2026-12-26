## The trial page of the animal toys: a picture for faces, hats, moments, views, backs and the game's cameras, each made at
## the TV's size with what it is to show. It is not part of the game.
extends "res://tests/case.gd"

const Pages := preload("res://scripts/toys_trial/pages.gd")


## How many meshes each page draws at least.
func test_every_page_is_made_at_the_tvs_size() -> void:
	# Heads and toys are 2 meshes each. Faces and hats: two pages, each 4 animals x 8 (faces; 6 hats and two under a
	# halo); 4 rows x 7 moments; all 8 animals from 3 sides in front and 3 behind; and at least 8 toys and 8 drivers
	# in the two cameras.
	var want: Dictionary[String, int] = {"faces": 64, "faces2": 64, "hats": 64, "hats2": 64, "moments": 56,
		"views": 48, "behind": 48, "game": 32}
	eq(Pages.NAMES, ["faces", "faces2", "hats", "hats2", "moments", "views", "behind", "game"] as Array[String],
		"the pages")
	for page: String in want:
		var view := Pages.make(page)
		tree.root.add_child(view)
		await settle()
		eq(view.size, Vector2i(1920, 1080), page + " size")
		var meshes := 0
		for node in view.find_children("*", "MeshInstance3D", true, false):
			meshes += 1 if (node as MeshInstance3D).mesh != null else 0
		check(meshes >= want[page], "%s: %d meshes" % [page, meshes])
		view.free()
