## A picture in which nothing changed costs next to nothing: no question to the rules is asked again, no piece, sign or
## ring is put where it already is, and no style is set again. What does change shows at once.
extends "res://tests/shape_big_case.gd"

const Outline := preload("res://scripts/shape/shape_outline.gd")
const PieceModels := preload("res://scripts/shape/shape_models.gd")
const Scene := preload("res://scripts/shape/shape_scene.gd")

const PICTURES := 30
const FRAME_S := 1.0 / 60.0
const ELSEWHERE := Vector3(-7, 3, -7)


## Counts how often the rules ask how far a pointer is from it.
class Asked:
	extends "res://scripts/shape/shape_outline.gd"
	var times := 0

	func distance_to(point: Vector2, at: Vector2, angle_deg: float) -> float:
		times += 1
		return super(point, at, angle_deg)


var _game: Match
var _view: BigView


## Four players, two a side, with empty hands over the left board's shelf; piece 1 lies loose on the left board.
func _set_up() -> void:
	var layout := layout_for(TV, 2)
	_game = new_match(layout)
	_view = view_of(_game, layout)
	var board := _game.boards[0]
	board.lies[1].state = Lie.State.LOOSE
	board.lies[1].pos = board.frames.board_frame.get_center()
	_game.hand_of(0).pointer = board.frames.shelf.cells[0].get_center()
	_game.hand_of(2).pointer = board.frames.shelf.cells[2].get_center()
	_pictures(PICTURES)


func _pictures(count: int) -> void:
	for i in count:
		_view.show_match(_game, FRAME_S)


func test_what_an_empty_hand_would_take_is_worked_out_once() -> void:
	_set_up()
	var board := _game.boards[0]
	var was := board.puzzle.pieces[1].outline
	var outline := Asked.new(was.kind, was.points, was.radius)
	board.puzzle.pieces[1].outline = outline
	_pictures(PICTURES)
	# At most what the pictures before already knew: two distances for each of the left board's two hands.
	check(outline.times <= 4, "asked %d times in %d still pictures" % [outline.times, PICTURES])
	var before := outline.times
	_game.hand_of(0).pointer += Vector2(0.5, 0)
	_pictures(1)
	eq(outline.times - before, 2, "asked for the hand that moved")


func test_a_still_picture_puts_no_piece_where_it_is() -> void:
	_set_up()
	var board := _view.boards[0]
	var shelved := _game.boards[0].frames.shelf.pieces[0]
	var stood := board.pieces[1].transform
	var small := board.pieces[shelved].transform
	# Put aside by hand: only a picture that places it anew brings it back.
	board.pieces[1].position = ELSEWHERE
	board.pieces[shelved].position = ELSEWHERE
	_pictures(PICTURES)
	eq(board.pieces[1].position, ELSEWHERE, "the loose piece was not touched")
	eq(board.pieces[shelved].position, ELSEWHERE, "nor was the one in its cell")
	_game.boards[0].lies[2].layer += 1
	_pictures(1)
	eq(board.pieces[1].transform, stood, "a change stands the loose one again")
	eq(board.pieces[shelved].transform, small, "and the small one, as small")


## A piece just taken from its cell is on its way to full size while its toy lifts it.
func test_a_piece_is_as_large_whether_it_is_lifted_before_or_after_the_shelf_is_shown() -> void:
	var drawn: Array[Transform3D] = []
	for lifted_first: bool in [true, false]:
		_set_up()
		var board := _game.boards[0]
		var node := _view.boards[0]
		give(_game, 0, board.frames.shelf.pieces[0])
		node.show_lies(board)
		if lifted_first:
			node.lift(_game.hand_of(0).held, 1.04, Vector2(1, 2))
		# A third of the way from its cell: 0.2 s are the whole.
		node.show_shelf(board, PackedColorArray(), _view._time_s + 0.2 / 3.0)
		if not lifted_first:
			node.lift(_game.hand_of(0).held, 1.04, Vector2(1, 2))
		drawn.append(node.pieces[_game.hand_of(0).held].transform)
	eq(drawn[1], drawn[0], "the order does not matter")
	check(drawn[0].basis.get_scale().x < 1.04, "on its way: %s" % drawn[0].basis.get_scale())


## Two boards after as many changes each: that many changes alone do not say that it is the same picture.
func test_another_round_as_far_on_gets_its_own_signs() -> void:
	_set_up()
	var layout := layout_for(TV, 2)
	for piece: int in [1, 2]:
		_game = new_match(layout)
		_game.boards[0].lies[piece].state = Lie.State.WRONG
		_pictures(1)
		check(_view.marks[0].wrong_parts.has(piece), "piece %d is marked wrong" % piece)


## Places are (x, z, size).
func test_a_ring_stays_under_its_toy_and_goes_with_it() -> void:
	_set_up()
	var toys: Array[int] = [0, 2]
	for along: float in [0.0, -6.0]:
		_game.hand_of(0).pointer.y += along
		_pictures(PICTURES)
		for seat in 2:
			var feet := _view.hands[toys[seat]].toy.spot()
			eq(_view.rings[0].places[seat], Vector3(feet.x, feet.y, 1.0), "toy %d after %s" % [toys[seat], along])
	_game.phase = Match.Phase.OVER
	_pictures(1)
	eq(_view.rings[0].places[0].z, 0.0, "no size with its toy gone")


## What the rings' multimesh holds is no use here: without a window the engine keeps nothing of it. So these rings keep
## what is sent to it instead.
class Sent:
	extends "res://scripts/shape/worker_rings.gd"
	var places_sent: Dictionary[int, Transform3D] = {}
	var colors_sent: Dictionary[int, Color] = {}
	var times := 0

	func write(index: int, place: Transform3D, color: Color) -> void:
		places_sent[index] = place
		colors_sent[index] = color
		times += 1
		super(index, place, color)


## Rings that keep what they send, in place of the left board's.
func _sent_rings() -> Sent:
	var sent := Sent.new()
	_view.boards[0].add_child(sent)
	sent.fill(2)
	_view.rings[0] = sent
	_pictures(1)
	return sent


func _check_sent(sent: Sent, when: String) -> void:
	for seat in 2:
		var toy := _view.hands[seat * 2].toy
		eq(flat_xz(sent.places_sent[seat].origin), toy.spot(), "place %d %s" % [seat, when])
		eq(sent.places_sent[seat].basis, Basis.IDENTITY, "size %d %s" % [seat, when])


func test_the_rings_send_where_their_toys_went_and_nothing_else() -> void:
	_set_up()
	var sent := _sent_rings()
	eq(sent.times, 2, "both at first")
	_check_sent(sent, "at first")
	_pictures(200)
	sent.times = 0
	_pictures(PICTURES)
	eq(sent.times, 0, "nothing for toys that stand")
	_game.hand_of(0).pointer.y -= 6.0
	_pictures(3)
	check(sent.times >= 3, "each step of the toy")
	_check_sent(sent, "on the way")
	_pictures(PICTURES)
	_check_sent(sent, "there")


func test_the_rings_send_their_players_colors() -> void:
	_set_up()
	var sent := _sent_rings()
	var feet := sent.places_sent[0]
	for set_number: int in [1, 2, 0]:
		PlayerColors.use(set_number)
		_pictures(1)
		for seat in 2:
			eq(sent.colors_sent[seat], PlayerColors.of(seat * 2), "ring %d in color set %d" % [seat, set_number])
	_game.leave(0)
	_pictures(1)
	var gray := sent.colors_sent[0]
	check(absf(gray.r - gray.g) < 0.01 and absf(gray.g - gray.b) < 0.01, "gray while away: %s" % gray)
	_game.come_back(0)
	_pictures(1)
	eq(sent.colors_sent[0], PlayerColors.of(0), "its color again")
	check(sent.places_sent[0].origin.distance_to(feet.origin) < 1.0, "where it was")


func test_a_ring_goes_and_comes_back_with_its_toy() -> void:
	_set_up()
	var sent := _sent_rings()
	_game.phase = Match.Phase.OVER
	_pictures(1)
	eq(sent.places_sent[0].basis.get_scale(), Vector3.ZERO, "no size without its toy")
	_game.phase = Match.Phase.PLAYING
	_pictures(1)
	_check_sent(sent, "back")


func test_an_away_toy_that_stands_where_it_was_sent_is_not_drawn_again() -> void:
	_set_up()
	_game.leave(0)
	var toy := _view.hands[0].toy
	toy.stand_at(toy.spot() + Vector2(6, 0))
	_view.show_match(_game, FRAME_S)
	for i in 300:
		toy.pose(_game.hand_of(0), PackedVector2Array(), FRAME_S)
	toy.body.position = ELSEWHERE
	toy.pose(_game.hand_of(0), PackedVector2Array(), FRAME_S)
	eq(toy.body.position, ELSEWHERE, "not drawn")
	toy.stand_at(toy.spot() + Vector2(0, 6))
	toy.pose(_game.hand_of(0), PackedVector2Array(), FRAME_S)
	check(toy.body.position.distance_to(ELSEWHERE) > 1.0, "drawn when it is sent on")


func test_new_signs_have_no_old_outline() -> void:
	_set_up()
	_game.boards[0].lies[1].state = Lie.State.WRONG
	_pictures(1)
	var signs := _view.marks[0]
	check(signs.wrong.mesh != null, "marked")
	for step in signs.steps(_game.boards[0].puzzle):
		step.run.call()
	_game = new_match(layout_for(TV, 2))
	_pictures(1)
	check(signs.wrong.mesh == null, "nothing is wrong on the new board")


func test_a_frame_changes_color_also_when_the_same_list_is_used_again() -> void:
	_set_up()
	var board := _game.boards[0]
	var inks := PackedColorArray([Color.RED, Color.BLUE])
	var node := _view.boards[0]
	node.show_shelf(board, inks, 1.0)
	var was := node.shelf.mesh
	inks[0] = Color.GREEN
	node.show_shelf(board, inks, 1.0)
	check(node.shelf.mesh != was, "drawn in the new color")


func test_a_held_circle_has_its_corners_worked_out_once() -> void:
	var circle := Outline.new(Outline.Kind.CIRCLE, PackedVector2Array(), 6.0)
	var rim := PieceModels.rim_of(circle)
	eq(rim.size(), 64, "corners")
	# The first corner is straight up, the 17th a quarter turn on: to the right.
	check(rim[0].distance_to(Vector2(0, -6)) < 0.001 and rim[16].distance_to(Vector2(6, 0)) < 0.001, "round its middle")
	check(is_same(PieceModels.rim_of(circle), rim), "the same corners the next time")


## How often the node has told of a new theme or drew itself, counted from now on.
static func _count_of(happening: Signal) -> Array[int]:
	var count: Array[int] = [0]
	happening.connect(func() -> void: count[0] += 1)
	return count


func test_still_pictures_set_no_style_and_draw_no_stick() -> void:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.phone = true
	scene.tv = false
	await mount(scene, Vector2i(956, 440))
	scene.set_process(false)
	scene.start(Loader.new().load_puzzle("train"))
	await settle()
	var clock := _count_of(scene.clock.theme_changed)
	var grab := _count_of(scene.pad.grab.theme_changed)
	var stick := _count_of(scene.pad.draw)
	for i in 5:
		scene.show_state()
		await tree.process_frame
	eq([clock[0], grab[0], stick[0]], [0, 0, 0], "clock and Grab told of a new theme, stick drawn")
	scene.pad.touch.stick_value = Vector2(0.5, 0)
	scene.game.time_left_s = 10.0
	scene.show_state()
	await tree.process_frame
	check(clock[0] > 0, "the warning shows")
	eq(stick[0], 1, "the stick is drawn where it is pushed")
