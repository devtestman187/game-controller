## The rise of the ending: where the pieces and the model's parts are at which time, the stand, the sails, the
## fireworks' clock, the draws and that posing builds nothing.
extends "res://tests/reveal_case.gd"

const ShapeView := preload("res://scripts/shape/shape_view.gd")

## Times over the whole ending and some way onto the end card.
const TIMES: Array[float] = [0.0, 0.5, 0.95, 1.2, 1.45, 1.8, 2.2, 3.0, 4.0, 5.0, 6.0, 9.0]


## Pieces dropped a little off their targets, as a snap never leaves them, so that the start is what was handed over.
func _lying(puzzle: Puzzle) -> Done:
	var done := _done(puzzle)
	for i in done.pieces.size():
		done.pieces[i].pos += Vector2(0.4, -0.3)
		done.pieces[i].angle_deg += 7.0
	return done


func test_every_puzzle_starts_exactly_where_its_pieces_lay() -> void:
	var ids := Loader.new().library_ids()
	eq(ids.size(), 18, "puzzles in the index")
	for id in ids:
		var puzzle := _puzzle(id)
		var done := _lying(puzzle)
		var reveal := await _reveal(puzzle, done)
		var view := ShapeView.new(false)
		await mount(view, Vector2i(100, 100))
		view.show_puzzle(puzzle)
		eq(reveal.pieces.size(), puzzle.pieces.size(), id + " pieces")
		reveal.pose(0.0)
		for i in puzzle.pieces.size():
			var placed := _placed(done, puzzle.pieces[i].id)
			view.place_piece(i, placed.pos, placed.angle_deg)
			var node := _node(reveal, done, placed.piece.id)
			check(node.visible and node.mesh != null, "%s %s shows" % [id, placed.piece.id])
			check(node.global_transform.is_equal_approx(view.pieces[i].global_transform),
				"%s %s: got %s, want %s" % [id, placed.piece.id, node.global_transform, view.pieces[i].global_transform])
		unmount()


func test_every_model_part_ends_at_its_own_place() -> void:
	var puzzle := _puzzle("windmill")
	var reveal := await _reveal(puzzle, _done(puzzle))
	check(reveal.model != null, "a model")
	if reveal.model == null:
		return
	var home := ToyModel.new(Models.load_data("windmill"))
	reveal.pose(Reveal.LENGTH_S)
	check(reveal.model.visible, "the model shows")
	for piece in puzzle.pieces:
		var node := reveal.model.part(piece.id)
		check(node != null, "a part for " + piece.id)
		if node != null:
			check(node.transform.is_equal_approx(home.part(piece.id).transform),
				"%s: got %s, want %s" % [piece.id, node.transform, home.part(piece.id).transform])
	check(reveal.model.part("extra").transform.is_equal_approx(home.part("extra").transform), "the base")
	for node in reveal.pieces:
		check(not node.visible, "a piece that handed over is gone")
	home.free()


func test_without_a_model_every_piece_ends_standing_at_its_own_place() -> void:
	for id in Loader.new().library_ids():
		var puzzle := _puzzle(id)
		var done := _done(puzzle)
		var reveal := await _reveal(puzzle, done, false)
		reveal.pose(Reveal.LENGTH_S)
		check(reveal.stand.position.z > 20.0, "%s stands out from the board: %s" % [id, reveal.stand.position])
		for piece in puzzle.pieces:
			var node := _node(reveal, done, piece.id)
			var on := _on_stand(reveal, node)
			# The board is 80 x 72 around the stage's middle, and up on the stage is up on the screen.
			var want := Vector2(piece.target.x - 40.0, 36.0 - piece.target.y)
			var got := Vector2(on.origin.x + reveal.pivot.x, on.origin.y + reveal.pivot.y)
			check(node.visible, "%s %s stays" % [id, piece.id])
			check(got.distance_to(want) < 0.01, "%s %s: got %s, want %s" % [id, piece.id, got, want])
			check(on.basis.get_scale().y > 2.0, "%s %s is thick: %s" % [id, piece.id, on.basis.get_scale()])
		unmount()


func test_swapped_twins_glide_to_their_own_parts() -> void:
	var puzzle := _puzzle("windmill")
	var done := _done(puzzle)
	_swap(done, "hub", "sun")
	_swap(done, "meadow left", "meadow right")
	_placed(done, "meadow left").angle_deg += 180.0
	_placed(done, "hub").angle_deg = 137.0
	var reveal := await _reveal(puzzle, done)
	if reveal.model == null:
		check(false, "a model")
		return
	# The pieces are fully grown and have reached their parts' places; the model's parts are still on their way.
	reveal.pose(1.45)
	for id: String in ["hub", "sun", "meadow left", "meadow right"]:
		var on := _on_stand(reveal, _node(reveal, done, id))
		var part := reveal.model.part(id)
		var want := Vector2(part.position.x, part.position.y + reveal.model.position.y)
		check(Vector2(on.origin.x, on.origin.y).distance_to(want) < 0.01,
			"%s: got %s, want %s" % [id, on.origin, want])


func test_swapped_twins_without_a_model_end_at_their_own_places() -> void:
	var puzzle := _puzzle("windmill")
	var done := _done(puzzle)
	_swap(done, "hub", "sun")
	_swap(done, "meadow left", "meadow right")
	_placed(done, "meadow right").angle_deg += 180.0
	var reveal := await _reveal(puzzle, done, false)
	reveal.pose(Reveal.LENGTH_S)
	# The targets in the file: hub (38, 21), sun (66, 12), meadows (24, 60) and (46, 60); board middle (40, 36).
	var want: Dictionary[String, Vector2] = {"hub": Vector2(-2, 15), "sun": Vector2(26, 24),
		"meadow left": Vector2(-16, -24), "meadow right": Vector2(6, -24)}
	for id in want:
		var on := _on_stand(reveal, _node(reveal, done, id))
		var got := Vector2(on.origin.x + reveal.pivot.x, on.origin.y + reveal.pivot.y)
		check(got.distance_to(want[id]) < 0.01, "%s: got %s, want %s" % [id, got, want[id]])


func test_a_piece_turns_the_short_way_counting_its_symmetry() -> void:
	# Puzzle, piece, the angle it lies at, the turn it makes: a rectangle looks the same after half a turn, a
	# circle at any angle, this triangle of a sail only after a whole turn.
	var cases: Array[Array] = [["windmill", "sail right", 270.0, 0.0], ["windmill", "sail right", 100.0, -10.0],
		["windmill", "sail right", 280.0, -10.0], ["windmill", "hub", 137.0, 0.0], ["boat", "jib", 350.0, 10.0],
		["boat", "jib", 170.0, -170.0]]
	for row in cases:
		var of_puzzle: String = row[0]
		var puzzle := _puzzle(of_puzzle)
		var done := _done(puzzle)
		var id: String = row[1]
		_placed(done, id).angle_deg = row[2]
		var reveal := await _reveal(puzzle, done, false)
		var node := _node(reveal, done, id)
		var last := 0.0
		var total := 0.0
		for i in 31:
			reveal.pose(i * 0.05)
			var now := _turn_deg(_on_stand(reveal, node))
			if i > 0:
				total += angle_difference(deg_to_rad(last), deg_to_rad(now))
			last = now
		var want: float = row[3]
		check(absf(rad_to_deg(total) - want) < 0.1, "%s at %s: turned %.2f, want %s" % [id, row[2], rad_to_deg(total),
			want])
		unmount()


func test_the_end_holds_on_the_end_card_while_the_sails_turn() -> void:
	var puzzle := _puzzle("windmill")
	var reveal := await _reveal(puzzle, _done(puzzle))
	if reveal.model == null:
		check(false, "a model")
		return
	reveal.pose(6.0)
	var stand := reveal.stand.transform
	var sails := reveal.model.sail_angle
	reveal.pose(8.0)
	check(stand.is_equal_approx(reveal.stand.transform), "the stand holds")
	check(stand.origin.z > 20.0, "it stands: %s" % stand.origin)
	# 27 degrees a second for 2 s more.
	var turned := rad_to_deg(fposmod(reveal.model.sail_angle - sails, TAU))
	check(absf(turned - 54.0) < 0.5, "sails turned %.2f, want 54" % turned)
	check(not reveal.model.turns_by_itself, "only the reveal's time turns them")


func test_a_moment_looks_the_same_however_it_was_reached() -> void:
	var puzzle := _puzzle("windmill")
	var done := _done(puzzle)
	var reveal := await _reveal(puzzle, done)
	if reveal.model == null:
		check(false, "a model")
		return
	for t: float in [0.0, 1.3, 2.2]:
		reveal.pose(t)
		var first: Array = [reveal.stand.transform, reveal.model.visible, reveal.model.sail_angle,
			reveal.model.material.get_shader_parameter("rows")]
		for node in reveal.pieces:
			first.append_array([node.transform, node.visible])
		reveal.pose(7.0)
		reveal.pose(t)
		var again: Array = [reveal.stand.transform, reveal.model.visible, reveal.model.sail_angle,
			reveal.model.material.get_shader_parameter("rows")]
		for node in reveal.pieces:
			again.append_array([node.transform, node.visible])
		check(first == again, "the same at %s" % t)
		check(first[3] != null, "the parts were placed at %s" % t)


func test_the_fireworks_run_on_the_reveals_time_and_tint_the_model_by_the_dark() -> void:
	var puzzle := _puzzle("windmill")
	var reveal := await _reveal(puzzle, _done(puzzle))
	if reveal.model == null:
		check(false, "a model")
		return
	var paint := reveal.fireworks.material_override as ShaderMaterial
	reveal.pose(2.2)
	eq(paint.get_shader_parameter("now"), 2.2, "the fireworks' time")
	check(reveal.fireworks.visible and reveal.fireworks.is_visible_in_tree(), "they show")
	var day := _light(reveal)
	check(day.size() == 3 and day[0] == Vector3.ZERO, "no tint by day: %s" % day)
	reveal.pose(2.2, 1.0)
	var dusk := _light(reveal)
	check(dusk.size() == 3 and dusk[0].length() > 0.5, "tint at dusk: %s" % dusk)
	var at: Variant = reveal.model.material.get_shader_parameter("burst_at")
	check(at is PackedVector3Array and at == reveal.fireworks.burst_at(), "where they burst: %s" % at)


func _light(reveal: Reveal) -> PackedVector3Array:
	var value: Variant = reveal.model.material.get_shader_parameter("burst_light")
	if value is PackedVector3Array:
		return value
	return PackedVector3Array()


func test_the_ending_adds_at_most_12_draws_and_posing_builds_nothing() -> void:
	var puzzle := _puzzle("windmill")
	var reveal := await _reveal(puzzle, _done(puzzle))
	if reveal.model == null:
		check(false, "a model")
		return
	eq(reveal.model.find_children("*", "GeometryInstance3D", true, false).size(), 1, "the model's draws")
	reveal.pose(0.0)
	var counts: Array[float] = [Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)]
	var most := 0
	for t in TIMES:
		reveal.pose(t, 0.5)
		var draws := 0
		for found in reveal.find_children("*", "GeometryInstance3D", true, false):
			draws += 1 if (found as GeometryInstance3D).is_visible_in_tree() else 0
		most = maxi(most, draws)
	eq([Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)], Array(counts), "objects, nodes, resources")
	# 11 pieces are drawn in play.
	check(most > 11 and most - 11 <= 12, "most draws at once: %d" % most)
