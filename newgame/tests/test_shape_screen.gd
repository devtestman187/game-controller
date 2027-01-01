## The Shape Race screen shows a round: pieces, pointer, marks and clock. The test puzzle has three 10 x 10
## squares with targets at field (36, 33), (66, 33) and (36, 63). A state is set by hand, then shown.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Readability := preload("res://tests/readability.gd")
const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")
const Models := preload("res://scripts/models.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")

const NEAR := 0.05
const RED := Color("#d63031")
const GREEN := Color("#1e8a4c")
const WHITE := Color("#ffffff")


func _scene(size := Vector2i(844, 390), safe: Variant = null) -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.safe = safe
	await mount(scene, size)
	scene.set_process(false)
	var piece := '{"id": "p%d", "shape": {"rect": [10, 10]}, "color": "sky", "at": [%d, %d]}'
	scene.start(Loader.new().parse('{"id": "t", "name": "t", "level": "easy", "pieces": [%s, %s, %s]}'
		% [piece % [0, 20, 20], piece % [1, 50, 20], piece % [2, 20, 50]], "t"))
	return scene


func _lay(scene: Scene, i: int, state: Lie.State, at: Vector2) -> void:
	var lie: Lie = scene.game.board.lies[i]
	lie.state = state
	lie.pos = at
	lie.angle_deg = 0.0
	if state == Lie.State.HELD:
		scene.game.board.held = i
		scene.game.board.pointer = at
	# Long enough for a piece set by hand to be all the way out of its cell at the next picture.
	scene.time_s += 1.0


## The field box of the vertices of one color, or an empty box when there are none.
func _box(node: MeshInstance3D, color: Color) -> Rect2:
	var out := Rect2()
	var found := false
	if node.mesh == null or not node.visible:
		return out
	var arrays := node.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i in points.size():
		var c := colors[i]
		if Vector3(c.r - color.r, c.g - color.g, c.b - color.b).length() > 0.02:
			continue
		var at := node.transform * points[i]
		if not found:
			out = Rect2(at.x, at.z, 0, 0)
			found = true
		out = out.expand(Vector2(at.x, at.z))
	return out


func _at(node: Node3D) -> Vector2:
	return Vector2(node.position.x, node.position.z)


func test_the_pieces_stand_where_the_round_has_them() -> void:
	var scene: Scene = await _scene()
	_lay(scene, 0, Lie.State.LOOSE, Vector2(120, 40))
	_lay(scene, 1, Lie.State.TRAY, Vector2(130, 70))
	scene.show_state()
	check(_at(scene.view.pieces[0]).distance_to(Vector2(120, 40)) < NEAR, "piece 0 at %s" % _at(scene.view.pieces[0]))
	check(_at(scene.view.pieces[1]).distance_to(Vector2(130, 70)) < NEAR, "piece 1 at %s" % _at(scene.view.pieces[1]))


func test_the_piece_dropped_last_lies_on_top_but_the_picture_keeps_its_order() -> void:
	var scene: Scene = await _scene()
	for i in 3:
		_lay(scene, i, Lie.State.LOOSE, Vector2(120, 40))
	scene.game.board.lies[0].layer = 900
	scene.show_state()
	var pieces := scene.view.pieces
	check(pieces[0].position.y > pieces[2].position.y, "the last dropped is on top")
	check(pieces[0].position.y < 2.0, "many drops do not pile up: %s" % pieces[0].position.y)
	_lay(scene, 0, Lie.State.LOCKED, Vector2(36, 33))
	_lay(scene, 1, Lie.State.LOCKED, Vector2(66, 33))
	scene.game.board.lies[1].layer = 1
	scene.show_state()
	check(pieces[1].position.y > pieces[0].position.y, "a later piece of the picture lies over an earlier one")


func test_the_held_piece_is_lifted_and_bigger() -> void:
	var scene: Scene = await _scene()
	_lay(scene, 0, Lie.State.HELD, Vector2(100, 50))
	# Another one out of its cell too, to compare with: the shelved ones are drawn small.
	_lay(scene, 1, Lie.State.LOOSE, Vector2(120, 40))
	# The toy lifts it: full size after a moment.
	_pass(scene, 0.5)
	var held := scene.view.pieces[0]
	var other := scene.view.pieces[1]
	check(held.position.y >= other.position.y + 4.0, "lifted: %s over %s" % [held.position.y, other.position.y])
	check(absf(held.basis.get_scale().x - 1.08) < 0.001, "held size %s" % held.basis.get_scale().x)
	check(absf(other.basis.get_scale().x - 1.0) < 0.001, "other size %s" % other.basis.get_scale().x)


## Lets the screen's time pass, so that the toy gets where it is going.
## The field box of the white disc of the one X.
func _badge(scene: Scene) -> Rect2:
	eq(scene.marks.crosses.pieces.size(), 1, "one X")
	check(scene.marks.crosses.is_visible_in_tree(), "and it shows")
	var mesh := scene.marks.crosses.multimesh.mesh
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = scene.marks.crosses.places[0]
	var out := _box(node, WHITE)
	node.free()
	return out


func _pass(scene: Scene, seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		scene.time_s += 0.05
		scene.show_state()


func _toy_shown(scene: Scene) -> bool:
	return scene.marks.toy.is_visible_in_tree()


func test_the_player_is_a_toy_beside_a_dot_at_the_pointer() -> void:
	var scene: Scene = await _scene()
	scene.game.board.pointer = Vector2(90, 60)
	_pass(scene, 1.0)
	check(_toy_shown(scene), "toy shown")
	check(scene.marks.dot.is_visible_in_tree(), "dot shown")
	check(_at(scene.marks.dot).distance_to(Vector2(90, 60)) < NEAR, "dot at %s" % scene.marks.dot.position)
	var spot := scene.marks.toy.spot()
	check(absf(spot.x - 90.0) >= 6.4 and spot.distance_to(Vector2(90, 60)) < 12.0, "toy beside it: %s" % spot)
	check(_box(scene.marks.dot, PlayerColors.of(0)).size.x >= 2.0, "in the player's color")
	check(scene.marks.toy.body.position.y > scene.view.pieces[0].position.y + 2.0, "toy over the pieces")


func test_the_toy_goes_when_the_round_is_over_and_no_end_was_told() -> void:
	var scene: Scene = await _scene()
	scene.show_state()
	check(_toy_shown(scene), "shown while playing")
	scene.game.phase = Round.Phase.TIME_UP
	scene.show_state()
	check(not _toy_shown(scene) and not scene.marks.dot.is_visible_in_tree(), "gone after time up")


func test_a_wrong_piece_has_a_red_edge_and_a_badge_at_its_corner() -> void:
	var scene: Scene = await _scene()
	_lay(scene, 0, Lie.State.LOOSE, Vector2(60, 50))
	scene.game.board.pointer = Vector2(60, 50)
	scene.show_state()
	eq(_box(scene.marks.signs, RED), Rect2(), "a loose piece has no mark")
	_lay(scene, 0, Lie.State.WRONG, Vector2(60, 50))
	scene.game.board.pointer = Vector2(90, 70)
	_pass(scene, 1.0)
	var red := _box(scene.marks.signs, RED)
	check(red.encloses(Rect2(55, 45, 10, 10)), "red edge around the piece: %s" % red)
	# The badge is a white disc on the top right corner.
	var badge := _badge(scene)
	check(badge.get_center().distance_to(Vector2(65, 45)) < 0.2, "badge at %s" % badge.get_center())
	check(badge.size.x >= 7.0, "badge big enough: %s" % badge.size.x)


## The toy took the board's left at the start, so with the pointer at x 72 it stands 7 left of that, over the piece's
## top right corner (65, 45): the badge takes the top left one.
func test_the_badge_goes_to_another_corner_when_the_toy_is_on_it() -> void:
	var scene: Scene = await _scene()
	_lay(scene, 0, Lie.State.WRONG, Vector2(60, 50))
	scene.game.board.pointer = Vector2(72, 50)
	_pass(scene, 1.0)
	check(absf(scene.marks.toy.spot().x - 65.0) < 0.2, "the toy is there: %s" % scene.marks.toy.spot())
	var badge := _badge(scene)
	check(badge.get_center().distance_to(Vector2(55, 45)) < 0.2, "badge at %s" % badge.get_center())


func test_the_ready_mark_shows_only_when_a_drop_would_snap() -> void:
	var scene: Scene = await _scene()
	_lay(scene, 0, Lie.State.HELD, Vector2(39.6, 33))
	scene.show_state()
	eq(_box(scene.marks.signs, GREEN), Rect2(), "3.6 units off")
	_lay(scene, 0, Lie.State.HELD, Vector2(39.5, 33))
	scene.show_state()
	var green := _box(scene.marks.signs, GREEN)
	check(green.encloses(Rect2(34.5, 28, 10, 10)), "green edge around the held piece: %s" % green)
	check(_box(scene.marks.signs, WHITE).size.x >= 7.0, "with a badge")
	eq(_box(scene.marks.signs, RED), Rect2(), "and no red")


func test_the_hint_glows_at_the_target_and_pulses() -> void:
	var scene: Scene = await _scene()
	_lay(scene, 0, Lie.State.HELD, Vector2(100, 50))
	scene.show_state()
	check(not scene.marks.hint.visible, "no hint yet")
	scene.game.hint_slot = 1
	scene.time_s = 0.25
	scene.show_state()
	var hint := scene.marks.hint
	check(hint.visible and hint.mesh != null, "hint shown")
	check(_at(hint).distance_to(Vector2(66, 33)) < NEAR, "hint at %s" % _at(hint))
	# 1 to 1.08 once a second: most at a quarter, least at three quarters.
	check(absf(hint.basis.get_scale().x - 1.08) < 0.001, "large %s" % hint.basis.get_scale().x)
	scene.time_s = 0.75
	scene.show_state()
	check(absf(hint.basis.get_scale().x - 1.0) < 0.001, "small %s" % hint.basis.get_scale().x)


## A dash of 1.8 starts every 6 units round the outline: 5 starts on a 28 unit square, and the one that passes a
## corner (6 to 7.8) is two bands, so 6 bands of 2 triangles. Each band also reaches half its width past both ends,
## which must still leave a gap: 4.2 - 2.2 = 2 units under the widest band.
func test_the_hint_line_is_dashed_all_the_way_round_with_gaps_that_show() -> void:
	var m := Models.Mesher.new()
	Shapes.dashes(m, Outline.rect_corners(7, 7), Vector2(2.2, 0.0), RED)
	eq(m.triangles(), 12, "triangles")
	# The first side from (-3.5, -3.5): bands cover up to 1.8 + 1.1 and from 6 - 1.1 along it.
	var points: PackedVector3Array = m.mesh(StandardMaterial3D.new()).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var inside := 0
	for point in points:
		inside += int(absf(point.z + 3.5) < 1.2 and point.x > -3.5 + 3.0 and point.x < -3.5 + 4.8)
	eq(inside, 0, "nothing in the gap")


func test_the_clock_shows_the_time_left_where_the_layout_says() -> void:
	var safe := Rect2(40, 10, 760, 370)
	var scene: Scene = await _scene(Vector2i(844, 390), safe)
	scene.show_state()
	eq(scene.clock.label.text, "2:00", "at the start")
	scene.game.time_left_s = 61.2
	scene.show_state()
	eq(scene.clock.label.text, "1:02", "a started second counts")
	var want := scene.fit.layout.clock
	check(scene.clock.position.distance_to(want.position) < NEAR, "clock at %s" % scene.clock.position)
	check(scene.clock.size.distance_to(want.size) < NEAR, "clock size %s" % scene.clock.size)


func test_the_warning_clock_changes_edge_and_pulses_under_15_seconds() -> void:
	var scene: Scene = await _scene()
	scene.game.time_left_s = 15.0
	scene.time_s = 0.25
	scene.show_state()
	var calm := (scene.clock.get_theme_stylebox("panel") as StyleBoxFlat)
	check(absf(scene.clock.scale.x - 1.0) < 0.001, "at 15 s it rests: %s" % scene.clock.scale.x)
	scene.game.time_left_s = 14.9
	scene.show_state()
	var warm := (scene.clock.get_theme_stylebox("panel") as StyleBoxFlat)
	check(absf(scene.clock.scale.x - 1.1) < 0.001, "pulses: %s" % scene.clock.scale.x)
	check(calm != null and warm != null and warm.border_width_top > calm.border_width_top, "thicker edge")
	check(calm != null and warm != null and warm.bg_color != calm.bg_color, "another color")


func test_the_text_is_readable_at_three_sizes_calm_and_warning() -> void:
	for size: Vector2i in SIZES:
		var scene: Scene = await _scene(size)
		for left: float in [120.0, 9.0]:
			scene.game.time_left_s = left
			scene.time_s = 0.25
			scene.show_state()
			await settle()
			var r := Readability.check(scene, Vector2(size))
			eq(r.faults, [] as Array[String], "faults at %s with %s s" % [size, left])
			eq(r.seen, 3, "the clock, Grab and Back")
		unmount()


func test_a_step_of_time_runs_the_round_and_the_screen() -> void:
	var scene: Scene = await _scene()
	scene.game.time_left_s = 10.05
	scene._process(0.0625)
	# 10.05 - 0.0625 = 9.9875, not exact in binary.
	check(absf(scene.game.time_left_s - 9.9875) < 0.000001, "the round stepped: %s" % scene.game.time_left_s)
	eq(scene.clock.label.text, "0:10", "and is shown")


func test_the_scene_takes_the_start_pages_contract_and_closes_what_it_opens() -> void:
	var scene: Scene = await _scene()
	check(scene.has_signal("finished") and scene.has_signal("back_requested"), "signals")
	var viewport := scene.get_viewport()
	eq(_listeners(viewport, scene), 1, "listening")
	viewport.remove_child(scene)
	eq(_listeners(viewport, scene), 0, "closed")
	scene.free()


## How many of the viewport's size listeners belong to the scene.
func _listeners(viewport: Viewport, scene: Scene) -> int:
	var count := 0
	for connection: Dictionary in viewport.size_changed.get_connections():
		var callable: Callable = connection["callable"]
		count += int(callable.get_object() == scene)
	return count
