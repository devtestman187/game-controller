## The trial page of the animal toys: a picture for faces, hats, moments, views and the game's cameras, each made at
## the TV's size with what it is to show. It is not part of the game.
extends "res://tests/case.gd"

const Pages := preload("res://scripts/toys_trial/pages.gd")


## How many meshes each page draws at least.
func test_every_page_is_made_at_the_tvs_size() -> void:
	# Heads and toys are 2 meshes each: 3 animals x 8 faces; 3 x 8 (6 hats, two under a halo); 4 rows x 7 moments;
	# 9 toys; and at least 5 toys and 5 drivers in the two cameras.
	var want: Dictionary[String, int] = {"faces": 48, "hats": 48, "moments": 56, "views": 18, "game": 20}
	eq(Pages.NAMES, ["faces", "hats", "moments", "views", "game"] as Array[String], "the pages")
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
