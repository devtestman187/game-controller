## The big screen's picture: its boards at the places and scale of the layout, one camera, light and sky, and nothing
## of the match changed by looking at it.
extends "res://tests/shape_big_case.gd"

const Constants := preload("res://scripts/shape/shape_constants.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Moment := preload("res://scripts/shape/worker_faces.gd")

## The most draws for two boards of the windmill (the brief).
const MOST_DRAWS := 80
## The longest one step of the building may take on this PC.
const MOST_STEP_MS := 8.0
const PICTURES := 60


## At 8 px a unit, the picture's top left (35, 38) is at (329.6, 75.6) and (1254.4, 75.6) on the TV, and at (169.6, 56)
## and (774.4, 56) on the tablet: there the margin is 4, the words 52, half of the 8.8 between the boards 35.2 and the
## field starts at x 22.6. The picture's bottom right is (42, 22) * 8 = (336, 176) further.
func test_both_boards_stand_where_the_layout_says_at_both_sizes() -> void:
	for row: Array in [[TV, Vector2(329.6, 75.6), Vector2(1254.4, 75.6)],
			[Vector2(1280, 800), Vector2(169.6, 56), Vector2(774.4, 56)]]:
		var screen: Vector2 = row[0]
		var layout := layout_for(screen, 2)
		var view := view_of(new_match(layout), layout, screen)
		eq(view.boards.size(), 2, "boards")
		if view.boards.size() != 2:
			return
		await mount(view, Vector2i(screen))
		for side in 2:
			var from: Vector2 = row[side + 1]
			for more: Vector2 in [Vector2.ZERO, Vector2(42, 22)]:
				var world := view.boards[side].global_transform * Vector3(35 + more.x, 0, 38 + more.y)
				var got := view.camera.unproject_position(world)
				var want := from + more * SCALE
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


## Without a layout the whole board and tray of playing alone (160 x 80 units from (0, 10)) stand in each half.
func test_without_a_layout_two_whole_boards_stand_side_by_side() -> void:
	var view := view_of(new_match(null), null)
	eq(view.boards.size(), 2, "boards")
	if view.boards.size() != 2:
		return
	await mount(view, Vector2i(TV))
	# Half is 960 px for 160 units: 6 px a unit. The field is 480 px high, so it starts at (1080 - 480) / 2 = 300.
	for side in 2:
		var got := view.camera.unproject_position(view.boards[side].global_transform * Vector3(0, 0, 10))
		check(got.distance_to(Vector2(960 * side, 300)) < NEAR, "board %d: %s" % [side, got])
	_views.erase(view)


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
	game.boards[1].lies[0].pos = Vector2(50, 100)
	view.show_match(game, 0.0)
	if view.boards.size() != 2:
		check(false, "boards")
		return
	eq(view.boards[1].pieces.size(), 4, "pieces")
	if view.boards[1].pieces.size() == 4:
		check(flat_xz(view.boards[1].pieces[0].position).distance_to(Vector2(50, 100)) < NEAR, "right")
		check(flat_xz(view.boards[0].pieces[0].position).distance_to(game.boards[0].lies[0].pos) < NEAR, "left")


## The windmill has 11 pieces and the pieces cast: 2 x (board + tray + 2 x 11) = 48, and 4 players' ring, head, lit
## target, sign and outline = 20, and by board the wrong outlines and two badge draws = 6. That is 74.
func test_two_windmill_boards_take_at_most_80_draws() -> void:
	var layout := layout_for(TV, 2)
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
	var layout := layout_for(TV, 2)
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
	var layout := layout_for(TV, 2)
	var game := new_match(layout, [0, 1, 0, 1], "windmill")
	var view := BigView.new()
	_views.append(view)
	var steps := view.plan(game, layout, TV, looks(4))
	# Two boards' and four hands' meshes and 11 pieces make far more than a handful of steps.
	check(steps.size() >= 20, "steps: %d" % steps.size())
	var longest := 0.0
	var slow := ""
	for step in steps:
		var began := Time.get_ticks_usec()
		step.run.call()
		var ms := (Time.get_ticks_usec() - began) / 1000.0
		if ms > longest:
			longest = ms
			slow = step.kind
	print("longest step %s %.2f ms of %d" % [slow, longest, steps.size()])
	check(longest <= MOST_STEP_MS, "%s took %.2f ms" % [slow, longest])
	eq(view.boards.size(), 2, "boards")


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
