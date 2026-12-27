## The big screen's picture: its boards at the places and scale of the layout, one camera, light and sky, and nothing
## of the match changed by looking at it.
extends "res://tests/shape_big_case.gd"

const Constants := preload("res://scripts/shape/shape_constants.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Moment := preload("res://scripts/shape/worker_faces.gd")
const KeptState := preload("res://tests/kept_state.gd")

## The most draws for two boards of the windmill: the brief's 78, and one a board for the shelf's outlines, which are a
## draw of their own so that a turning piece builds nothing (the brief of that change allows up to 4 a board).
const MOST_DRAWS := 80
## The longest one step of the building may take on this PC.
const MOST_STEP_MS := 8.0
const PICTURES := 60


## The picture's two corners on the field are drawn at the corners of the layout's board (test_shape_big_layout.gd).
func test_both_boards_stand_where_the_layout_says_at_both_sizes() -> void:
	for screen: Vector2 in [TV, Vector2(1280, 800)]:
		var layout := layout_for(screen, 2)
		var view := view_of(new_match(layout), layout, screen)
		eq(view.boards.size(), 2, "boards")
		if view.boards.size() != 2:
			return
		await mount(view, Vector2i(screen))
		for side in 2:
			var picture := layout.frames.board_frame
			for corner: Vector2 in [Vector2.ZERO, Vector2.ONE]:
				var at := picture.position + picture.size * corner
				var got := view.camera.unproject_position(view.boards[side].global_transform * Vector3(at.x, 0, at.y))
				var want := layout.boards[side].position + layout.boards[side].size * corner
				check(got.distance_to(want) < NEAR, "%s board %d: %s, want %s" % [screen, side, got, want])
		_views.erase(view)


func test_there_is_one_camera_one_light_and_one_sky() -> void:
	var layout := layout_for(TV, 2)
	var view := view_of(new_match(layout), layout)
	eq(view.find_children("*", "Camera3D", true, false).size(), 1, "cameras")
	eq(view.find_children("*", "Light3D", true, false).size(), 1, "lights")
	eq(view.find_children("*", "WorldEnvironment", true, false).size(), 1, "skies")


func test_everybody_on_one_board_shows_one_board() -> void:
	var layout := layout_for(TV, 1)
	var view := view_of(new_match(layout, [0, 0]), layout)
	eq(view.boards.size(), 1, "boards")
	eq(view.hands.size(), 2, "hands")


func test_looking_at_a_match_changes_nothing_in_it() -> void:
	var layout := layout_for(TV, 2)
	var game := new_match(layout)
	give(game, 0, 1)
	var view := view_of(game, layout)
	var before := _state(game)
	view.show_match(game, 0.5)
	eq(_state(game), before, "the match")


func test_the_pieces_stand_where_each_board_has_them() -> void:
	var layout := layout_for(TV, 2)
	var game := new_match(layout)
	var view := view_of(game, layout)
	# Out of their cells, each where a hand left it.
	game.boards[0].lies[0].state = Lie.State.LOOSE
	game.boards[1].lies[0].state = Lie.State.LOOSE
	game.boards[1].lies[0].pos = Vector2(50, 100)
	view.show_match(game, 1.0)
	if view.boards.size() != 2:
		check(false, "boards")
		return
	eq(view.boards[1].pieces.size(), 4, "pieces")
	if view.boards[1].pieces.size() == 4:
		check(flat_xz(view.boards[1].pieces[0].position).distance_to(Vector2(50, 100)) < NEAR, "right")
		check(flat_xz(view.boards[0].pieces[0].position).distance_to(game.boards[0].lies[0].pos) < NEAR, "left")


## The windmill has 11 pieces and the pieces cast: 2 x (board + shelf + its marks + 2 x 11) = 50, and 4 players' ring,
## head, lit target, sign and outline = 20, and by board the wrong outlines and two badge draws = 6. That is 76. With
## the tray it was 74, and the shelf may add 2 a board. The shelf's outlines are one more a board.
func test_two_windmill_boards_take_at_most_80_draws() -> void:
	var layout := layout_for(TV, 2, "windmill")
	var game := new_match(layout, [0, 1, 0, 1], "windmill")
	eq(game.boards[0].lies.size(), 11, "pieces")
	for player in 4:
		give(game, player, player)
		on_target(game, player, player)
		game.hand_of(player).hint_slot = player
	for side in 2:
		game.boards[side].lies[9].state = Lie.State.WRONG
	var view := view_of(game, layout)
	view.show_match(game, 0.1)
	var draws := _draws(view)
	check(draws >= 60 and draws <= MOST_DRAWS, "draws: %d" % draws)


## Four hands move and two carry a piece for 60 pictures: no node, mesh or material may be new.
func test_moving_hands_build_nothing() -> void:
	var layout := layout_for(TV, 2, "windmill")
	var game := new_match(layout, [0, 1, 0, 1], "windmill")
	give(game, 0, 1)
	give(game, 1, 2)
	var view := view_of(game, layout)
	view.show_match(game, 0.0)
	var start: Array[Vector2] = []
	for player in 4:
		start.append(game.hand_of(player).pointer)
	var parts := _parts(view)
	# A toy swaps between the faces that the steps built.
	for look in looks(4):
		for face: int in Moment.Face.values():
			parts[Faces.moment(look.animal, look.face, face).get_instance_id()] = true
	var nodes := view.find_children("*", "", true, false).size()
	var new_parts := 0
	# The hands go once round a circle, so how far they got is the farthest they were.
	var farthest := PackedFloat64Array([0, 0, 0, 0])
	for picture in PICTURES:
		var controls: Array[Controls] = []
		for player in 4:
			var push := Controls.new()
			push.move = Vector2.from_angle(TAU * picture / PICTURES + player) * 0.8
			controls.append(push)
		game.step(1.0 / 60.0, controls)
		view.show_match(game, 1.0 / 60.0)
		for part in _parts(view):
			new_parts += int(not parts.has(part))
		for player in 4:
			farthest[player] = maxf(farthest[player], game.hand_of(player).pointer.distance_to(start[player]))
	eq(new_parts, 0, "meshes and materials not there at the start")
	eq(view.find_children("*", "", true, false).size(), nodes, "nodes")
	for player in 4:
		check(farthest[player] > 5.0, "player %d moved %s" % [player, farthest[player]])
	check(parts.size() > 20, "parts: %d" % parts.size())


func test_building_two_boards_is_split_in_steps_of_at_most_8_ms() -> void:
	var layout := layout_for(TV, 2, "windmill")
	var game := new_match(layout, [0, 1, 0, 1], "windmill")
	var kinds: Array[String] = []
	var best := await smallest(_board_ms.bind(layout, game, KeptState.new(), kinds), MOST_STEP_MS)
	# Two boards' and four hands' meshes and 11 pieces make far more than a handful of steps.
	check(best.size() >= 20, "steps: %d" % best.size())
	var longest: float = best.max()
	var slow := kinds[best.find(longest)]
	print("longest step %s %.2f ms of %d" % [slow, longest, best.size()])
	check(longest <= MOST_STEP_MS, "%s took %.2f ms" % [slow, longest])


# One go: a new picture built from the stores as they were, each step's time in ms.
func _board_ms(layout: Big, game: Match, stores: KeptState, kinds: Array[String]) -> Array[float]:
	stores.restore()
	kinds.clear()
	var view := BigView.new()
	var took: Array[float] = []
	for step in view.plan(game, layout, TV, looks(4)):
		var began := Time.get_ticks_usec()
		step.run.call()
		took.append((Time.get_ticks_usec() - began) / 1000.0)
		kinds.append(step.kind)
	eq(view.boards.size(), 2, "boards")
	view.free()
	return took


func test_a_freed_picture_leaves_no_node_behind() -> void:
	var before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var layout := layout_for(TV, 2)
	var game := new_match(layout)
	var view := BigView.new()
	view.build(game, layout, TV, looks(4))
	view.show_match(game, 0.1)
	check(view.find_children("*", "MeshInstance3D", true, false).size() > 8, "something was built")
	view.free()
	eq(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), before, "orphan nodes")


func _state(game: Match) -> Array:
	var out: Array = [game.phase, game.time_left_s]
	for board in game.boards:
		for lie in board.lies:
			out.append_array([lie.state, lie.pos, lie.angle_deg, lie.layer])
		for hand in board.hands:
			out.append_array([hand.pointer, hand.held, hand.hint_slot])
	return out


## The draws a picture takes: every mesh shown, once more when it casts a shadow, and each group of like things once.
func _draws(view: BigView) -> int:
	var count := 0
	for node: Node in view.find_children("*", "GeometryInstance3D", true, false):
		var shape := node as GeometryInstance3D
		if not seen(shape, view):
			continue
		var filled := false
		if shape is MeshInstance3D:
			filled = (shape as MeshInstance3D).mesh != null
		elif shape is MultiMeshInstance3D:
			var many := (shape as MultiMeshInstance3D).multimesh
			filled = many != null and many.visible_instance_count != 0
		if filled:
			count += 2 if shape.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON else 1
	return count


## The ids of every mesh and material the picture draws with.
func _parts(view: BigView) -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	for node: Node in view.find_children("*", "GeometryInstance3D", true, false):
		var things: Array[Resource] = [(node as GeometryInstance3D).material_override]
		if node is MeshInstance3D:
			things.append((node as MeshInstance3D).mesh)
		elif (node as MultiMeshInstance3D).multimesh != null:
			things.append((node as MultiMeshInstance3D).multimesh)
			things.append((node as MultiMeshInstance3D).multimesh.mesh)
		for thing in things:
			if thing != null:
				out[thing.get_instance_id()] = true
	return out
