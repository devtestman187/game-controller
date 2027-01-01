## The toys on the big screen's boards: the piece in hand, the badges, where the toys stand on a way from the tray to
## the board, two on one board, a hand that goes away, and the dot at an empty hand's pointer.
extends "res://tests/shape_big_case.gd"

const Toy := preload("res://scripts/shape/worker_toy.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")

const FRAME_S := 0.05
## The held piece's size: the board's own for a piece in hand.
const HELD := 1.08


## The house on whole boards and trays, two players a side.
func _match() -> Array:
	var game := new_match(null)
	return [game, view_of(game, null)]


static func _run(view: BigView, game: Match, seconds: float) -> void:
	for i in roundi(seconds / FRAME_S):
		view.show_match(game, FRAME_S)


func test_the_held_piece_is_as_big_as_the_toy_says_and_its_shadow_lies_aside() -> void:
	var set_up := _match()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	give(game, 0, 0)
	_run(view, game, 0.6)
	var piece := view.boards[0].pieces[0]
	var shade := view.boards[0].shades[0]
	check(absf(piece.scale.x - HELD) < 0.001, "lifted: %s" % piece.scale.x)
	eq(piece.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no second shadow")
	check(seen(shade, view), "a shadow")
	# The shade is the piece's child: both in the board's units.
	var at := (piece.transform * shade.transform).origin
	var aside := flat_xz(at) - flat_xz(piece.position)
	check(aside.x > 1.0 and aside.y > 1.0, "down and to the right: %s" % aside)
	check(at.y < piece.position.y, "under the piece")
	check(at.y > view.boards[0].pieces[3].position.y + 1.0, "over the pieces that lie")
	eq(shade.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "the shadow casts none")
	check(absf(view.marks[0].outlines[0].basis.get_scale().x - 1.0) < 0.001, "the outline is as built for 1.08")
	game.hand_of(0).held = -1
	game.boards[0].lies[0].state = Lie.State.LOOSE
	_run(view, game, FRAME_S)
	eq(piece.scale.x, 1.0, "down again")
	eq(piece.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "with its own shadow")
	check(not seen(shade, view), "no other shadow")


## A heavy piece does not rise while it is tugged at: 1.0 and not 1.08, and the outline is that much smaller.
func test_a_heavy_piece_stays_small_while_tugged_and_its_outline_fits() -> void:
	var set_up := _match()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	give(game, 0, 0)
	game.hand_of(0).weight = Hand.Weight.HEAVY
	_run(view, game, 0.1)
	eq(view.boards[0].pieces[0].scale.x, 1.0, "still down")
	var outline := view.marks[0].outlines[0].basis.get_scale().x
	check(absf(outline - 1.0 / HELD) < 0.001, "outline %s" % outline)


func _badge_clear(view: BigView, side: int, at: Vector2, what: String) -> void:
	var least := Shapes.BADGE_RADIUS + Shapes.BADGE_RIM
	for player in 4:
		if player % 2 != side:
			continue
		for box in view.hands[player].toy.covers():
			var near := at.clamp(box.position, box.end)
			check(at.distance_to(near) >= least - 0.05, "%s: badge %s under %s" % [what, at, box])


func test_a_toy_covers_no_badge() -> void:
	var set_up := _match()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	var board := game.boards[0]
	var lie := board.lies[1]
	lie.state = Lie.State.WRONG
	lie.pos = Vector2(60, 50)
	var box := board.puzzle.pieces[1].outline.bounds(lie.angle_deg)
	# The pointer 7 left of the piece's top right corner: the toy stands right of it, on the corner.
	game.hand_of(0).pointer = lie.pos + Vector2(box.end.x - 7.0, box.position.y)
	game.hand_of(2).pointer = Vector2(120, 80)
	_run(view, game, 0.5)
	var crosses := view.marks[0].crosses.multimesh
	eq(crosses.visible_instance_count, 1, "a cross")
	var at := crosses.get_instance_transform(0).origin
	_badge_clear(view, 0, Vector2(at.x, at.z), "wrong")
	give(game, 0, 0)
	on_target(game, 0, 0)
	_run(view, game, 0.5)
	eq(view.marks[0].checks.multimesh.visible_instance_count, 1, "a check")
	at = view.marks[0].checks.multimesh.get_instance_transform(0).origin
	_badge_clear(view, 0, Vector2(at.x, at.z), "fits")


## The share of the box that the toy lies over.
static func _covered(box: Rect2, toy: Toy) -> float:
	var over := box.intersection(toy.covers()[0])
	return over.get_area() / box.get_area()


## From both ends of the tray to both ends of the board, for a whole-field layout and one with the tray below.
func test_a_carried_piece_keeps_its_toy_in_the_room_and_off_its_target() -> void:
	for layout: Big in [null, layout_for(TV, 2)]:
		var game := new_match(layout)
		var view := view_of(game, layout)
		var frames := game.boards[0].frames
		var room := frames.board_frame.merge(frames.tray_frame)
		var half := Vector2(5, 5)
		var tray := frames.tray_frame.grow_individual(-half.x, -half.y, -half.x, -half.y)
		var board := frames.board_frame.grow_individual(-half.x, -half.y, -half.x, -half.y)
		var froms: Array[Vector2] = [tray.position + Vector2(0, tray.size.y), tray.end]
		var tos: Array[Vector2] = [board.position, Vector2(board.end.x, board.position.y),
			Vector2(board.position.x, board.end.y), board.end]
		for from in froms:
			for to in tos:
				_carry(view, game, from, to, room)


func _carry(view: BigView, game: Match, from: Vector2, to: Vector2, room: Rect2) -> void:
	var board := game.boards[0]
	var hand := game.hand_of(0)
	var toy := view.hands[0].toy
	# The toy walks to the piece with an empty hand, then takes it and chooses its side.
	board.lies[0].state = Lie.State.LOOSE
	hand.held = -1
	hand.pointer = from
	view.show_match(game, 1.0)
	give(game, 0, 0)
	hand.pointer = from
	board.lies[0].pos = from
	var target := Rect2(to - Vector2(5, 5), Vector2(10, 10))
	var outside := 0
	# The last pictures rest at the end, long enough for a hop to land.
	for i in 72:
		var at := from.lerp(to, minf(i / 60.0, 1.0))
		hand.pointer = at
		board.lies[0].pos = at
		view.show_match(game, FRAME_S)
		var box := toy.covers()[0]
		var over_top := Rect2(room.position.x, room.position.y - 5.75, room.size.x, room.size.y + 5.75)
		# A hop goes higher than the room for a moment; its feet do not.
		if not over_top.grow(4.05).encloses(box):
			outside += 1
	eq(outside, 0, "%s to %s: pictures with the toy outside %s" % [from, to, room])
	# Where it is put down the target is seen. On the way a toy that leads its piece can pass over it: the lit target
	# lies over the toys.
	var covered := _covered(target, toy)
	check(covered < 0.5, "%s to %s: covers %.2f of the target" % [from, to, covered])


func test_two_toys_on_one_board_do_not_stand_in_each_other() -> void:
	var set_up := _match()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	# Both right of the board's middle 56: the first takes the outer side and stands about at x 90. The second's outer
	# side is there too, so it takes the other one.
	give(game, 0, 0)
	game.hand_of(0).pointer = Vector2(80, 50)
	game.boards[0].lies[0].pos = Vector2(80, 50)
	_run(view, game, 0.3)
	give(game, 2, 1)
	game.hand_of(2).pointer = Vector2(76, 52)
	game.boards[0].lies[1].pos = Vector2(76, 52)
	_run(view, game, 0.5)
	var apart := view.hands[0].toy.spot().distance_to(view.hands[2].toy.spot())
	check(apart >= 8.8, "apart %s" % apart)


func test_a_hand_that_goes_away_with_a_piece_leaves_it_down() -> void:
	var set_up := _match()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	give(game, 0, 0)
	_run(view, game, 0.6)
	game.leave(0)
	_run(view, game, 0.2)
	eq(view.boards[0].pieces[0].scale.x, 1.0, "down")
	eq(view.boards[0].pieces[0].cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "its own shadow")
	check(not seen(view.boards[0].shades[0], view), "no other")
	check(seen(view.hands[0].toy, view), "the toy stays, gray")
	check(not seen(view.hands[0].dot, view), "no dot")
	check(has_color(view.hands[0].toy.body.mesh, Color("#9a9a9a").darkened(0.0)) or not has_color(
		view.hands[0].toy.body.mesh, PlayerColors.of(0)), "no color of its own")


## A player who left is still on the board when it is full: nothing may stand in front of the winners' model.
func test_an_away_players_toy_also_goes_into_the_emptied_shelf() -> void:
	var set_up := _match()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	game.hand_of(0).pointer = game.boards[0].frames.board_frame.get_center()
	_run(view, game, 0.3)
	game.leave(0)
	_run(view, game, 0.3)
	var toy := view.hands[0].toy
	var tray := game.boards[0].frames.tray_frame
	check(not tray.has_point(toy.spot()), "on the board before: %s" % toy.spot())
	game.phase = Match.Phase.OVER
	view.end(0)
	for piece in view.boards[0].pieces:
		piece.visible = false
	_run(view, game, 0.5)
	check(tray.has_point(toy.spot()), "in the shelf: %s in %s" % [toy.spot(), tray])
	check(tray.has_point(flat_xz(toy.ring.position)), "and drawn there: %s" % toy.ring.position)
	check(tray.has_point(flat_xz(view.rings[0].multimesh.get_instance_transform(0).origin)), "its ring too")


## Leaving puts the piece down, and the toy's gloves come off it: both at its own belly, 5.5 or less from its feet.
func test_a_player_who_leaves_takes_the_gloves_off_the_piece() -> void:
	var set_up := _match()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	give(game, 0, 0)
	_run(view, game, 0.6)
	var toy := view.hands[0].toy
	var feet := toy.spot()
	game.leave(0)
	_run(view, game, 0.2)
	eq(toy.spot(), feet, "it stays where it was")
	for glove: int in [2, 3]:
		# An empty hand's gloves are 7 - 1.5 beside the feet and 3 up, 1.2 above and below that.
		var off := flat_xz(toy.bits.places[glove].origin) - feet
		check(absf(absf(off.x) - 5.5) < NEAR and absf(absf(off.y + 3.0) - 1.2) < NEAR, "glove %d at %s" % [glove, off])


func test_an_empty_hand_has_a_dot_in_its_color_at_the_pointer() -> void:
	var set_up := _match()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	game.hand_of(1).pointer = Vector2(60, 40)
	_run(view, game, 0.3)
	var dot := view.hands[1].dot
	check(seen(dot, view), "shown")
	check(flat_xz(dot.position).distance_to(Vector2(60, 40)) < NEAR, "at the pointer: %s" % dot.position)
	check(has_color(dot.mesh, PlayerColors.of(1)), "in the player's color")
	check(dot.position.y > 22.0, "over every toy's head")
	give(game, 1, 0)
	_run(view, game, 0.1)
	check(not seen(dot, view), "none while it holds")


func test_the_toys_wear_their_players_colors_in_every_color_set() -> void:
	for set_number in 3:
		PlayerColors.use(set_number)
		var set_up := _match()
		var game: Match = set_up[0]
		var view: BigView = set_up[1]
		_run(view, game, 0.1)
		for player in 4:
			var want := PlayerColors.of(player)
			check(has_color(view.hands[player].toy.body.mesh, want), "set %d body %d" % [set_number, player])
			check(has_color(view.hands[player].dot.mesh, want), "set %d dot %d" % [set_number, player])
			var side := player % 2
			@warning_ignore("integer_division")
			var seat := player / 2
			check(view.rings[side].colors[seat].is_equal_approx(want), "set %d ring %d" % [set_number, player])
