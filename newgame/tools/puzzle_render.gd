## Draws a puzzle's four pictures with the game's own board, tray, pieces and light: the start (pieces in the tray)
## and the finished picture, by day and by night. Needs a real window: headless draws nothing.
extends RefCounted

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const Models := preload("res://scripts/shape/shape_models.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Deal := preload("res://scripts/shape/shape_deal.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Colors := preload("res://scripts/shape/rules/rules_colors.gd")
## The design field's shape, 16:9.
const SIZE_PX := Vector2i(1280, 720)
## The same start every time, so the same puzzle draws the same picture.
const SEED := 1
## Frames drawn before a picture is read back, so that the shadows are in it.
const SETTLE_FRAMES := 4


## Writes id-start-day.png and the three others into the folder and returns their names, or an empty list when one
## could not be written.
static func render(tree: SceneTree, puzzle: Puzzle, into: String) -> PackedStringArray:
	var port := SubViewport.new()
	port.size = SIZE_PX
	port.own_world_3d = true
	port.msaa_3d = Viewport.MSAA_4X
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var view := View.new()
	port.add_child(view)
	tree.root.add_child(port)
	view.show_puzzle(puzzle)
	view.fit(Vector2(SIZE_PX), Layout.of(Vector2(SIZE_PX), Rect2(Vector2.ZERO, Vector2(SIZE_PX))))
	var written := PackedStringArray()
	for look: String in Colors.BOARD_COLORS:
		var material := view.board.mesh.surface_get_material(0)
		view.board.mesh = Models.board_mesh(puzzle, material, Colors.BOARD_COLORS[look])
		for moment: String in ["start", "finished"]:
			_place(view, puzzle, moment == "start")
			for i in SETTLE_FRAMES:
				await RenderingServer.frame_post_draw
			var name := "%s-%s-%s.png" % [puzzle.id, moment, look.to_lower()]
			if port.get_texture().get_image().save_png(into.path_join(name)) != OK:
				port.queue_free()
				return PackedStringArray()
			written.append(name)
	port.queue_free()
	return written


static func _place(view: View, puzzle: Puzzle, at_start: bool) -> void:
	if not at_start:
		for i in puzzle.pieces.size():
			var piece := puzzle.pieces[i]
			view.place_piece(i, Constants.BOARD.position + piece.target, piece.target_angle_deg)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var lies := Deal.deal(puzzle, rng)
	for i in lies.size():
		view.place_piece(i, lies[i].pos, lies[i].angle_deg, lies[i].layer * View.LAYER_STEP)
