## What the big screen shows of each hand: the signs that are the hand's, its outline on the piece it holds, and what
## stands for the player.
extends "res://tests/shape_big_case.gd"

const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")
const HandMarks := preload("res://scripts/shape/shape_hand_marks.gd")

## The gray of a hand whose player is away.
const AWAY_GRAY := Color("#9a9a9a")


## Two boards of the house, players 0 and 2 on the left.
func _two_boards() -> Array:
	var layout := layout_for(TV, 2)
	var game := new_match(layout)
	return [game, view_of(game, layout)]


func test_two_hands_on_one_board_each_have_a_fitting_sign() -> void:
	var set_up := _two_boards()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	give(game, 0, 0)
	on_target(game, 0, 0)
	give(game, 2, 1)
	on_target(game, 2, 1)
	view.show_match(game, 0.1)
	eq(view.marks.size(), 2, "boards' marks")
	if view.marks.size() != 2 or view.marks[0].ready_signs.size() != 2:
		check(false, "a sign for each of two hands")
		return
	var left := view.marks[0]
	for hand in 2:
		check(seen(left.ready_signs[hand], view), "left hand %d is ready" % hand)
		check(has_color(left.ready_signs[hand].mesh, Shapes.READY), "the sign is green")
		var target := game.boards[0].target_at(hand)
		check(flat_xz(left.ready_signs[hand].position).distance_to(target) < NEAR, "hand %d: its own piece" % hand)
		check(not seen(view.marks[1].ready_signs[hand], view), "nothing on the right")
	eq(left.checks.multimesh.visible_instance_count, 2, "check badges")
	# Ten units beside its target the first piece does not fit.
	game.hand_of(0).pointer += Vector2(10, 0)
	game.boards[0].lies[0].pos += Vector2(10, 0)
	view.show_match(game, 0.1)
	check(not seen(left.ready_signs[0], view), "off the target")
	check(seen(left.ready_signs[1], view), "the other stays")
	eq(left.checks.multimesh.visible_instance_count, 1, "one badge")


func test_the_lit_target_belongs_to_the_hand_that_holds_the_piece() -> void:
	var set_up := _two_boards()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	give(game, 0, 0)
	give(game, 2, 1)
	game.hand_of(2).hint_slot = 1
	view.show_match(game, 0.1)
	if view.marks.size() != 2 or view.marks[0].lit.size() != 2:
		check(false, "a lit target for each hand")
		return
	check(not seen(view.marks[0].lit[0], view), "no hint for hand 0")
	check(seen(view.marks[0].lit[1], view), "hint for hand 1")
	check(flat_xz(view.marks[0].lit[1].position).distance_to(game.boards[0].target_at(1)) < NEAR, "on the slot")
	check(has_color(view.marks[0].lit[1].mesh, Shapes.HINT), "yellow")


func test_a_held_piece_is_outlined_in_its_players_color() -> void:
	var set_up := _two_boards()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	give(game, 2, 1)
	view.show_match(game, 0.1)
	if view.marks.size() != 2 or view.marks[0].outlines.size() != 2:
		check(false, "an outline for each hand")
		return
	var outline := view.marks[0].outlines[1]
	check(seen(outline, view), "shown")
	check(not seen(view.marks[0].outlines[0], view), "an empty hand has none")
	check(flat_xz(outline.position).distance_to(game.boards[0].lies[1].pos) < NEAR, "on the piece")
	var tint := outline.material_override as StandardMaterial3D
	check(tint != null and tint.albedo_color.is_equal_approx(PlayerColors.of(2)), "player 2's color")


func test_wrong_pieces_are_marked_on_their_own_board() -> void:
	var set_up := _two_boards()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	game.boards[1].lies[2].state = Lie.State.WRONG
	view.show_match(game, 0.1)
	if view.marks.size() != 2:
		check(false, "marks")
		return
	check(seen(view.marks[1].wrong, view) and has_color(view.marks[1].wrong.mesh, Shapes.WRONG), "red on the right")
	eq(view.marks[1].crosses.multimesh.visible_instance_count, 1, "one cross")
	check(view.marks[0].wrong.mesh == null, "nothing on the left")
	game.boards[1].lies[2].state = Lie.State.LOOSE
	view.show_match(game, 0.1)
	check(view.marks[1].wrong.mesh == null, "gone")
	eq(view.marks[1].crosses.multimesh.visible_instance_count, 0, "no cross")


func test_four_players_have_rings_of_four_colors() -> void:
	var view: BigView = _two_boards()[1]
	eq(view.hands.size(), 4, "hands")
	if view.hands.size() != 4:
		return
	for player in 4:
		for other in 4:
			eq(has_color(view.hands[player].ring.mesh, PlayerColors.of(other)), player == other,
				"ring %d has color %d" % [player, other])


func test_the_ring_is_at_the_pointer_and_gray_while_away() -> void:
	var set_up := _two_boards()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	if view.hands.size() != 4:
		check(false, "hands")
		return
	give(game, 3, 2)
	game.hand_of(3).pointer += Vector2(2, 1)
	game.hand_of(3).grip = Vector2(2, 1)
	view.show_match(game, 0.1)
	var ring := view.hands[3].ring
	check(flat_xz(ring.position).distance_to(game.hand_of(3).pointer) < NEAR, "ring at the pointer")
	var piece := view.boards[1].pieces[2]
	check(flat_xz(piece.position).distance_to(game.boards[1].lies[2].pos) < NEAR, "the piece keeps its place")
	check(ring.position.y > piece.position.y, "over the piece")
	check(has_color(view.hands[0].ring.mesh, PlayerColors.of(0)), "here")
	game.leave(0)
	view.show_match(game, 0.1)
	check(has_color(view.hands[0].ring.mesh, AWAY_GRAY), "gray ring")
	check(not has_color(view.hands[0].ring.mesh, PlayerColors.of(0)), "no color")
	check(has_color(view.hands[0].head.mesh, AWAY_GRAY.darkened(0.15)), "gray body")
	game.come_back(0)
	view.show_match(game, 0.1)
	check(has_color(view.hands[0].ring.mesh, PlayerColors.of(0)), "back")


func test_no_hand_is_shown_after_the_match() -> void:
	var set_up := _two_boards()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	if view.hands.size() != 4:
		check(false, "hands")
		return
	view.show_match(game, 0.1)
	check(seen(view.hands[0].ring, view), "shown while playing")
	game.phase = Match.Phase.OVER
	view.show_match(game, 0.1)
	for player in 4:
		check(not seen(view.hands[player].ring, view) and not seen(view.hands[player].head, view), "gone")


func test_the_outline_of_a_held_square_has_four_plain_corners() -> void:
	var square := PackedVector2Array([Vector2(-5, -5), Vector2(5, -5), Vector2(5, 5), Vector2(-5, 5)])
	var around := HandMarks.around(square)
	eq(around.size(), 1, "one line")
	eq(around[0].size(), 4, "no corner is cut off")
