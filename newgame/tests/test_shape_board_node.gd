## One board, its tray and pieces as a node with nothing to see it by, which playing alone and the big screen share.
extends "res://tests/case.gd"

const BoardNode := preload("res://scripts/shape/shape_board_node.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")

const NEAR := 0.05


func test_a_board_node_shows_its_puzzle_without_camera_light_or_sky() -> void:
	var node := BoardNode.new()
	node.show_puzzle(Loader.new().load_puzzle("house"))
	eq(node.pieces.size(), 4, "pieces")
	eq(node.find_children("*", "Camera3D", true, false).size(), 0, "cameras")
	eq(node.find_children("*", "Light3D", true, false).size(), 0, "lights")
	eq(node.find_children("*", "WorldEnvironment", true, false).size(), 0, "skies")
	eq(node.find_children("*", "MeshInstance3D", true, false).size(), 11, "board, tray, shelf marks, 4 pieces and their 4 shades")
	if node.pieces.size() == 4:
		# The door's target is (40, 55) on the board, which starts at (16, 13): field (56, 68).
		var door := node.pieces[2].position
		check(Vector2(door.x, door.z).distance_to(Vector2(56, 68)) < NEAR, "door at %s" % door)
	node.free()


func test_playing_alone_draws_its_board_with_the_same_node() -> void:
	var view := View.new()
	view.show_puzzle(Loader.new().load_puzzle("house"))
	var script: GDScript = view.get_script()
	eq(script.get_base_script(), BoardNode, "what draws the board")
	eq(view.find_children("*", "MeshInstance3D", true, false).size(), 11,
		"one board, tray, 4 pieces, 4 shades and the shelf's marks")
	view.free()
